#!/usr/bin/env bash
# Prints game folder names to build. Includes _TEMPLATE so the starter cannot rot.
# On pull requests, prints only games touched by the diff, unless shared code or
# the toolchain changed (then every game).
set -euo pipefail

root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
cd "$root"

all() {
  find games -mindepth 2 -maxdepth 2 -name 'default.project.json' -printf '%h\n' \
    | sed 's#^games/##' \
    | sort
}

if [[ "${GITHUB_EVENT_NAME:-}" != "pull_request" ]]; then
  echo "Not a pull request; building every game." >&2
  all
  exit 0
fi

if [[ -z "${BASE_SHA:-}" ]] || ! git cat-file -e "${BASE_SHA}^{commit}" 2>/dev/null; then
  echo "Base commit unavailable; building every game." >&2
  all
  exit 0
fi

changed=$(git diff --name-only "$BASE_SHA" HEAD)
if printf '%s\n' "$changed" | grep -Eq '^(packages/|scripts/|rokit\.toml|stylua\.toml|selene\.toml|\.github/workflows/)'; then
  echo "Shared code or toolchain changed; building every game." >&2
  all
  exit 0
fi

echo "Building games touched by this pull request." >&2
while IFS= read -r game; do
  [[ -z "$game" ]] && continue
  if printf '%s\n' "$changed" | grep -q "^games/${game}/"; then
    printf '%s\n' "$game"
  fi
done < <(all)
