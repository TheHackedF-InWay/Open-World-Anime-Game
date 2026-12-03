#!/usr/bin/env bash
# Fails the PR when the handoff sections are missing or still placeholders.
set -euo pipefail

root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
cd "$root"

body=${PR_BODY:-}
body=${body//$'\r'/}
if [[ -z "${body//[[:space:]]/}" ]]; then
  echo "PR description is empty. Use the pull request template." >&2
  exit 1
fi

missing=0

require_heading() {
  local heading="$1"
  if ! grep -qxF "$heading" <<< "$body"; then
    echo "Missing heading: $heading" >&2
    missing=1
  fi
}

section_text() {
  local heading="$1"
  awk -v h="$heading" '
    $0 == h { found = 1; next }
    found && ($0 ~ /^## / || $0 ~ /^### /) { exit }
    found { print }
  ' <<< "$body"
}

require_text() {
  local heading="$1"
  local text
  text=$(section_text "$heading" | sed '/^[[:space:]]*$/d')
  if [[ -z "$text" ]]; then
    echo "Section is empty: $heading" >&2
    missing=1
  fi
}

require_heading "## Game"
require_heading "## Spec"
require_heading "## Handoff"
require_heading "### What was done"
require_heading "### Files changed"
require_heading "### Decisions"
require_heading "### Open questions"
require_heading "### How to verify"
require_heading "### Next step"
require_heading "## Acceptance criteria"
require_heading "## Checklist"

require_text "## Game"
require_text "## Spec"
require_text "### What was done"
require_text "### Files changed"
require_text "### Decisions"
require_text "### Open questions"
require_text "### How to verify"
require_text "### Next step"
require_text "## Acceptance criteria"

game=$(section_text "## Game")
spec=$(section_text "## Spec")

if printf '%s\n' "$game" "$spec" | grep -q 'SLUG'; then
  echo "Replace games/SLUG with the real game folder, or with repo for a shared-only change." >&2
  missing=1
fi

game_line=$(printf '%s\n' "$game" | grep -E '^(repo|games/[A-Za-z0-9_-]+/?)$' | sed -n '1p' || true)
if [[ -z "$game_line" ]]; then
  echo "Game section must be a line 'repo' or 'games/<slug>'." >&2
  missing=1
elif [[ "$game_line" == games/* ]]; then
  game_dir=${game_line%/}
  if [[ ! -d "$game_dir" ]]; then
    echo "Game folder not found: $game_dir" >&2
    missing=1
  fi
fi

spec_path=$(printf '%s\n' "$spec" | grep -Eo 'games/[A-Za-z0-9_./-]+\.md|docs/[A-Za-z0-9_./-]+\.md' | sed -n '1p' || true)
if [[ -z "$spec_path" ]]; then
  echo "Spec section must include a markdown path under games/ or docs/." >&2
  missing=1
elif [[ ! -f "$spec_path" ]]; then
  echo "Spec file not found: $spec_path" >&2
  missing=1
fi

if [[ "$missing" -ne 0 ]]; then
  exit 1
fi

echo "PR description has the handoff sections."
