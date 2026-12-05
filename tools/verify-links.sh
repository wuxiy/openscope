#!/usr/bin/env bash
# OpenScope instruction-text reference integrity check.
#
# Instruction files (AGENTS.md routing tables, docs indexes, context files) may
# only reference repo paths that actually exist. Dangling routing references
# (e.g. docs for an engine that is not vendored here) fail this check.
#
# Checked reference forms per manifest file, outside fenced code blocks:
#   1. backticked path-like tokens (slash, "./" prefix, or known extension)
#   2. markdown links [text](relative-path)
# Tokens with glob/placeholder characters ({}, <>, *) and runtime-created paths
# (dependencies/, _tmp/, .env) are skipped. Extension-only tokens resolve
# against repo root first, then the referencing file's directory.
set -euo pipefail
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

MANIFEST=(
  AGENTS.md
  README.md
  docs/index.md
  docs/context/project-context.md
  docs/context/ai-autonomy-policy.md
  docs/context/codebase-map.md
  docs/context/conventions.md
  docs/context/source-of-truth-and-precedence.md
  docs/agents/workflow.md
  docs/agents/task-routing.md
  docs/agents/planning-and-audit.md
  docs/agents/docs-structure-and-maintenance.md
  docs/skills/README.md
  docs/backlog/README.md
  docs/backlog/00-roadmap-authoring-guide.md
  docs/plans/README.md
  docs/plans/00-plan-authoring-and-execution-guide.md
  docs/architecture/README.md
)

FAILS=0

is_skipped_path() { # path
  case "$1" in
    dependencies/*|_tmp/*|*/.env|.env|*.env.local) return 0 ;;
    *) return 1 ;;
  esac
}

has_known_ext() { # token
  case "$1" in
    *.md|*.sh|*.yaml|*.yml|*.json|*.mjs|*.js|*.ts|*.java|*.xml|*.jar|*.py|*.go|*.example|openscope) return 0 ;;
    *) return 1 ;;
  esac
}

looks_like_path() { # token
  case "$1" in
    .[!/]*) return 1 ;;                                   # dot-prefixed pattern tokens
    *"{"*|*"}"*|*"<"*|*">"*|*"*"*|*"..."*) return 1 ;;   # placeholder/glob
    *NNN*|*topic*|*slug*|*YYYY*|*HHmm*) return 1 ;;      # template filename patterns
    *20[0-9][0-9]-[0-9][0-9]-[0-9][0-9]*) return 1 ;;     # dated illustrative examples
  esac
  case "$1" in
    ./*) return 0 ;;
    */) return 0 ;;                                       # directory hint
    */*) has_known_ext "$1" && return 0 ;;
    *) has_known_ext "$1" && return 0 ;;                  # sibling/root file
  esac
  return 1
}

note_missing() { # file refkind token
  echo "  FAIL $1 references missing path ($2): \`$3\`"
  FAILS=$((FAILS+1))
}

check_token() { # file token refkind
  lp="${2#./}"
  [ -z "$lp" ] && return 0
  is_skipped_path "$lp" && return 0
  if [ ! -e "$lp" ] && [ ! -e "$(dirname "$f")/$lp" ]; then
    # last resort: a single tracked file with this basename (cross-dir refs)
    hits=$(git ls-files | awk -F/ -v n="$lp" '$NF == n' | wc -l | tr -d ' ')
    if [ "$hits" != "1" ]; then
      note_missing "$1" "$3" "$2"
    fi
  fi
}

for f in "${MANIFEST[@]}"; do
  if [ ! -f "$f" ]; then
    note_missing "(manifest)" "entry" "$f"
    continue
  fi
  # strip fenced code blocks before scanning
  plain=$(awk '/^```/{t=!t; next} /^~~~/{t=!t; next} !t' "$f")
  # backticked path-like tokens
  while IFS= read -r tok; do
    [ -n "$tok" ] || continue
    case "$tok" in *\ *) continue ;; esac
    looks_like_path "$tok" && check_token "$f" "$tok" backtick
  done < <(printf '%s\n' "$plain" | grep -oE '`[^`]+`' | tr -d '`' || true)
  # markdown relative links (strip anchors; ignore external/fragment-only)
  while IFS= read -r link; do
    [ -n "$link" ] || continue
    case "$link" in http*|mailto:*|\#*"") continue ;; esac
    case "$link" in *\ *|*"{"*|*"<"*|*"*"*) continue ;; esac
    link="${link%%#*}"
    [ -z "$link" ] && continue
    check_token "$f" "$link" mdlink
  done < <(printf '%s\n' "$plain" | grep -oE '\]\([^)]+\)' | sed 's/^](//; s/)$//' || true)
done

echo "[verify-links] checked ${#MANIFEST[@]} instruction files"
if [ "$FAILS" -eq 0 ]; then
  echo "[verify-links] PASSED"
else
  echo "[verify-links] FAILED ($FAILS dangling references)" >&2
  exit 1
fi
