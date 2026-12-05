#!/usr/bin/env bash
# OpenScope V0.1 BOM resolver.
# Resolves exact-tag multi-arch manifest digests and writes them back into
# distribution/bom.yaml. Idempotent; --check only validates existing entries.
#
# Resolution order:
#   1. registry API via curl (anonymous token flow; ghcr.io or docker.io per plan())
#   2. local Docker daemon image RepoDigest (works through configured mirrors)
#   3. remote daemon via SSH when REMOTE_HOST is set
# Fails with non-zero exit if any digest cannot be resolved (AC-A1/A2 gate).
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BOM_FILE="$ROOT_DIR/distribution/bom.yaml"
REMOTE_HOST="${REMOTE_HOST:-}"   # optional; never hardcode the validation host
SSH_OPTS=(-o BatchMode=yes -o StrictHostKeyChecking=yes -o ConnectTimeout=10)

# resolve <registry> <repo> <tag> -> prints sha256:... or exits 1
resolve_ghcr() { # repo tag
  local repo="$1" tag="$2" tok url
  tok=$(curl -fsS --max-time 25 "https://ghcr.io/token?scope=repository:$repo:pull&service=ghcr.io" | sed -E 's/.*"token":"([^"]+)".*/\1/') || return 1
  url="https://ghcr.io/v2/$repo/manifests/$tag"
  curl -fsSI --max-time 25 -H "Authorization: Bearer $tok" \
    -H "Accept: application/vnd.oci.image.index.v1+json, application/vnd.docker.distribution.manifest.list.v2+json" \
    "$url" | tr -d '\r' | awk 'tolower($1)=="docker-content-digest:" {print $2}' || return 1
}

resolve_dockerhub() { # repo tag
  local repo="$1" tag="$2" tok url
  tok=$(curl -fsS --max-time 20 "https://auth.docker.io/token?service=registry.docker.io&scope=repository:$repo:pull" | sed -E 's/.*"token":"([^"]+)".*/\1/') || return 1
  url="https://registry-1.docker.io/v2/$repo/manifests/$tag"
  curl -fsSI --max-time 25 -H "Authorization: Bearer $tok" \
    -H "Accept: application/vnd.oci.image.index.v1+json, application/vnd.docker.distribution.manifest.list.v2+json" \
    "$url" | tr -d '\r' | awk 'tolower($1)=="docker-content-digest:" {print $2}' || return 1
}

resolve_daemon() { # repo tag
  # RepoDigests may mix registry-qualified names (docker.io/<repo>, mirrors, other
  # registries). Only entries whose repo path ends with the canonical repo can back
  # this registry's pin: e.g. for prom/prometheus the ghcr.io/prometheus/prometheus
  # entry carries the divergent ghcr index digest and must be skipped. Print nothing
  # (fall through to the next resolver) when no entry matches.
  docker image inspect --format '{{range .RepoDigests}}{{println .}}{{end}}' "$1:$2" 2>/dev/null \
    | awk -v canon="$1" 'index($0, "/" canon "@") > 0 || index($0, canon "@") == 1 {sub(/^[^@]+@/, ""); print; exit}'
}

resolve_remote_daemon() { # repo tag
  ssh "${SSH_OPTS[@]}" "$REMOTE_HOST" \
    "docker image inspect --format '{{index .RepoDigests 0}}' '$1:$2' 2>/dev/null | sed -E 's/^[^@]+@//'" 2>/dev/null || return 1
}

# image key -> "registry|repo|tag"
plan() { # key
  case "$1" in
    otelcol-contrib) echo "ghcr|open-telemetry/opentelemetry-collector-releases/opentelemetry-collector-contrib|0.159.0" ;;
    prometheus)      echo "dockerhub|prom/prometheus|v3.14.0" ;;  # maintainer 2026-12-06: resolve from the deployment registry; since v3.16.0 the ghcr index digest diverges from docker.io
    tempo)           echo "dockerhub|grafana/tempo|3.0.3" ;;
    loki)            echo "dockerhub|grafana/loki|3.7.6" ;;
    grafana)         echo "dockerhub|grafana/grafana|13.2.0" ;;
    query-curl)      echo "dockerhub|curlimages/curl|8.10.1" ;;
    *) echo "unknown-key" ;;
  esac
}

set_digest() { # key digest
  awk -v k="^  $1:" -v d="$2" '
    $0 ~ k {on=1}
    on && /^    digest:/ {print "    digest: " d; on=0; next}
    {print}
  ' "$BOM_FILE" > "$BOM_FILE.tmp" && mv "$BOM_FILE.tmp" "$BOM_FILE"
}

echo "OpenScope BOM resolver — $BOM_FILE"
[ -f "$BOM_FILE" ] || { echo "BOM file missing: $BOM_FILE" >&2; exit 1; }

if [ "${1:-}" = "--check" ]; then
  bad=0
  for key in otelcol-contrib prometheus tempo loki grafana query-curl; do
    d=$(awk -v k="^  $key:" '$0 ~ k {on=1} on && /^    digest:/ {sub(/^[^:]*: */, ""); print; exit}' "$BOM_FILE")
    if printf '%s' "$d" | grep -qE '^sha256:[0-9a-f]{64}$'; then
      echo "  ok $key $d"
    else
      echo "  FAIL $key digest='${d:-<empty>}'"; bad=1
    fi
  done
  jdk_sha=$(awk '/^  java-jdk:/{on=1} on && /^    sha256:/{sub(/^[^:]*: */, ""); print; exit}' "$BOM_FILE")
  jdk_source=$(awk '/^  java-jdk:/{on=1} on && /^    source:/{sub(/^[^:]*: */, ""); print; exit}' "$BOM_FILE")
  jdk_mirror=$(awk '/^  java-jdk:/{on=1} on && /^    mirror:/{sub(/^[^:]*: */, ""); print; exit}' "$BOM_FILE")
  if printf '%s' "$jdk_sha" | grep -qE '^[0-9a-f]{64}$' \
    && printf '%s' "$jdk_source" | grep -qE '^https://github\.com/adoptium/temurin21-binaries/releases/download/' \
    && printf '%s' "$jdk_mirror" | grep -qE '^https://'; then
    echo "  ok java-jdk sha256:$jdk_sha"
  else
    echo "  FAIL java-jdk pin sha='${jdk_sha:-<empty>}' source='${jdk_source:-<empty>}'"; bad=1
  fi
  [ "$bad" -eq 0 ] && echo "BOM digest check PASSED" || { echo "BOM digest check FAILED" >&2; exit 1; }
  exit 0
fi

for key in otelcol-contrib prometheus tempo loki grafana query-curl; do
  IFS='|' read -r registry repo tag <<< "$(plan "$key")"
  d=""
  case "$registry" in
    ghcr) d=$(resolve_ghcr "$repo" "$tag" || true) ;;
    dockerhub)
      d=$(resolve_dockerhub "$repo" "$tag" || true)
      [ -n "$d" ] || d=$(resolve_daemon "$repo" "$tag" || true)
      [ -n "$d" ] || d=$(resolve_remote_daemon "$repo" "$tag" || true)
      ;;
  esac
  if [ -n "$d" ]; then
    echo "  resolved $key $repo@$d"
    set_digest "$key" "$d"
  else
    echo "  UNRESOLVED $key ($registry/$repo:$tag)" >&2
    exit 1
  fi
done
echo "BOM updated. Run '$0 --check' to verify."
