#!/usr/bin/env bash
# OpenScope V0.1 docs consistency check (AC-B1).
set -euo pipefail
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"
fail=0

require() { # file
  [ -f "$1" ] && echo "  ok $1" || { echo "  FAIL missing $1"; fail=1; }
}

echo "[verify-docs] structure:"
require README.md
require OpenScope-项目架构.md
require OpenScope-技术架构.md
require distribution/bom.yaml
require distribution/standalone/docker-compose.yml
require distribution/standalone/.env.example
require distribution/standalone/config/collector/collector.yaml
require distribution/standalone/config/prometheus/prometheus.yml
require distribution/standalone/config/tempo/tempo.yaml
require distribution/standalone/config/loki/loki.yaml
require grafana/provisioning/datasources/prometheus.yml
require grafana/provisioning/datasources/tempo.yml
require grafana/provisioning/datasources/loki.yml
require grafana/provisioning/dashboards/dashboards.yml
require grafana/dashboards/overview/openscope-overview.json
require cli/openscope
require agents/java/manifest.yaml
require tools/resolve-bom.sh

echo "[verify-docs] placeholder & forbidden literal scan:"
if grep -rn "^[[:space:]]*image:.*latest" --include="*.yml" --include="*.yaml" distribution/ 2>/dev/null; then
  echo "  FAIL 'latest' used in distribution image references"; fail=1
else
  echo "  ok no 'latest' image references in distribution configs"
fi
if grep -rn "GF_ADMIN_PASSWORD: *.*admin" --include="*.yml" --include="*.yaml" grafana/ distribution/ 2>/dev/null; then
  echo "  FAIL default admin password leaked into config"; fail=1
else
  echo "  ok no default admin password in tracked config"
fi
if git grep -n "change-me-strong-password" -- ':!distribution/standalone/.env.example' ':!cli/openscope' ':!tools/verify-docs.sh' ':!docs/testing/2026/*' >/dev/null 2>&1; then
  echo "  FAIL example password placeholder outside .env.example"; fail=1
else
  echo "  ok example password only in .env.example"
fi

echo "[verify-docs] plan and acceptance state consistency:"
for plan in docs/plans/*-plan.md; do
  [ -f "$plan" ] || continue
  if sed -n '1,10p' "$plan" | grep -q 'Plan Status: completed'; then
    if grep -Eq '^Status: (planned|in progress)|^- \[ \]|pending independent|Status Note: open' "$plan"; then
      echo "  FAIL completed plan contains open phase/gate/evidence: $plan"
      fail=1
    else
      echo "  ok completed plan is textually closed: $plan"
    fi
  fi
done
if sed -n '1,8p' docs/testing/v0.1-acceptance-checklist.md | grep -q 'Checklist Status:.*accepted'; then
  if sed '/^## Final Verdict/,$d' docs/testing/v0.1-acceptance-checklist.md | grep -q '^- \[ \]'; then
    echo "  FAIL accepted checklist still contains unchecked items"
    fail=1
  elif ! grep -q '^- \[x\] `accepted`' docs/testing/v0.1-acceptance-checklist.md; then
    echo "  FAIL accepted checklist does not select the accepted verdict"
    fail=1
  else
    echo "  ok accepted checklist has no unchecked A-I items and selects accepted verdict"
  fi
else
  echo "  ok acceptance checklist is not claiming accepted closure"
fi

# --- BOM single-version authority (docs must not contradict distribution/bom.yaml) ---

bom_version() { # key -> prints tag (java-agent uses version:), v-prefix stripped
  awk -v k="^  $1:" '$0 ~ k {on=1} on && (/^    tag:/ || /^    version:/) {sub(/^[^:]*: */,""); sub(/^v/,""); print; exit}' distribution/bom.yaml
}

plan_version() { # key -> tag from resolve-bom.sh plan()
  grep -E "^[[:space:]]+$1\)" tools/resolve-bom.sh | head -n 1 | sed -E 's/.*\|([A-Za-z0-9._-]+)".*/\1/' || true
}

echo "[verify-docs] BOM single-version authority:"
for key in otelcol-contrib prometheus tempo loki grafana query-curl java-agent; do
  bt="$(bom_version "$key")"
  pt="$(plan_version "$key")"
  if [ -n "$pt" ] && [ "${pt#v}" != "${bt#v}" ]; then
    echo "  FAIL resolve-bom.sh plan() $key tag '$pt' != bom.yaml '$bt'"
    fail=1
  fi
done
for key in OTELCOL PROMETHEUS TEMPO LOKI GRAFANA; do
  case "$key" in OTELCOL) bomkey="otelcol-contrib" ;; *) bomkey="$(printf '%s' "$key" | tr '[:upper:]' '[:lower:]')" ;; esac
  lk="$(bom_version "$bomkey")"
  ev="$(grep -E "^OPEN_SCOPE_BOM_${key}=" distribution/standalone/.env.example | head -n 1 | cut -d= -f2 || true)"
  if [ -n "$ev" ] && [ "${lk#v}" != "${ev#v}" ]; then
    echo "  FAIL .env.example OPEN_SCOPE_BOM_${key}='${ev}' != bom.yaml '${lk}'"
    fail=1
  fi
done
bad_image=0
while IFS= read -r img; do
  [ -n "$img" ] || continue
  printf '%s\n' "$img" | grep -qE '^[[:space:]]*image: [^:]+:\$\{OPEN_SCOPE_BOM_[A-Z]+\}@\$\{OPEN_SCOPE_BOM_[A-Z]+_DIGEST\}[[:space:]]*$' \
    || { echo "  FAIL compose image not BOM-injected: $img"; bad_image=1; }
done < <(grep -E '^[[:space:]]*image:' distribution/standalone/docker-compose.yml || true)
[ "$bad_image" -eq 0 ] && echo "  ok compose images are BOM-injected"

# doc "label version" pairs must match the BOM (README / project-context / system-baseline)
docver_fail=0
check_doc_versions() { # file
  local f="$1" pair label version hit bt
  while IFS= read -r pair; do
    [ -n "$pair" ] || continue
    version="$(printf '%s\n' "$pair" | grep -oE '[0-9]+\.[0-9]+\.[0-9]+$' | head -n 1)"
    label="$(printf '%s\n' "$pair" | sed -E 's/[^a-z0-9]+v?[0-9]+\.[0-9]+\.[0-9]+$//')"
    [ -n "$version" ] && [ -n "$label" ] || continue
    hit=""
    case "$label" in
      *prometheus*) hit="prometheus" ;;
      *tempo*)      hit="tempo" ;;
      *loki*)       hit="loki" ;;
      *grafana*)    hit="grafana" ;;
      *collector*)  hit="otelcol-contrib" ;;
      *javaagent*|*agent*) hit="java-agent" ;;
    esac
    [ -n "$hit" ] || continue
    bt="$(bom_version "$hit")"
    if [ -n "$bt" ] && [ "${version#v}" != "$bt" ]; then
      echo "  FAIL $f: '$label ${version}' contradicts bom.yaml ($hit -> ${bt})"
      fail=1; docver_fail=1
    fi
  done < <(grep -oiE '[a-z][a-z-]*[^a-z0-9]{1,6}v?[0-9]+\.[0-9]+\.[0-9]+' "$f" | tr '[:upper:]' '[:lower:]' || true)
}
for df in README.md docs/context/project-context.md docs/architecture/system-baseline.md; do
  check_doc_versions "$df"
done
[ "$docver_fail" -eq 0 ] && echo "  ok README/project-context/system-baseline contain no BOM-contradicting versions"

# component tags live in bom.yaml only; a tag literal in a tool script is a drift
# surface an upgrade will miss. resolve-bom.sh plan() is covered by the parity check
# above; cli/openscope keeps one fallback default pending maintainer review.
hard_fail=0
while IFS= read -r tag; do
  [ -n "$tag" ] || continue
  tag_re="$(printf '%s' "$tag" | sed 's/\./\\./g')"
  hits="$(grep -nE "(^|[^0-9A-Za-z.])${tag_re}([^0-9.]|$)" tools/*.sh distribution/standalone/docker-compose.yml 2>/dev/null | grep -v '^tools/resolve-bom.sh:' || true)"
  if [ -n "$hits" ]; then
    echo "  FAIL component tag '$tag' hardcoded outside bom.yaml:"; printf '%s\n' "$hits" | sed 's/^/    /'
    hard_fail=1
  fi
done < <(awk '/^images:/{on=1} /^agents:/{on=0} on && /^    tag:/{sub(/^[^:]*: */,""); print}' distribution/bom.yaml)
if [ "$hard_fail" -eq 0 ]; then echo "  ok no component tag literals in tools/ or compose outside resolve-bom.sh plan()"; else fail=1; fi

# roadmaps consumed by the mission engine must keep the status-section heading its
# parser matches; any other heading yields zero phases (see docs/backlog/00-roadmap-authoring-guide.md)
roadmap_fail=0
for rf in $(grep -hoE '"roadmapPath"[[:space:]]*:[[:space:]]*"[^"]+"' missions/*.json | sed -E 's/.*"([^"]+)"$/\1/' || true); do
  if [ ! -f "$rf" ]; then
    echo "  FAIL mission roadmapPath file missing: $rf"; roadmap_fail=1
  elif ! grep -qE '^## (Work Item Status|阶段状态)[[:space:]]*$' "$rf"; then
    echo "  FAIL $rf: status section must be headed exactly '## Work Item Status' (engine parser contract)"; roadmap_fail=1
  fi
done
if [ "$roadmap_fail" -eq 0 ]; then echo "  ok every mission roadmapPath keeps the '## Work Item Status' section"; else fail=1; fi

if [ "$fail" -eq 0 ]; then echo "[verify-docs] PASSED"; else echo "[verify-docs] FAILED"; fi
exit "$fail"
