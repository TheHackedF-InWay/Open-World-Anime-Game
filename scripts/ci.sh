#!/usr/bin/env bash
# Formats, lints, builds changed games, and runs Lune tests.
set -euo pipefail

root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
cd "$root"

export PATH="$HOME/.rokit/bin:$PATH"

if ! command -v rojo >/dev/null 2>&1; then
  echo "rojo is not on PATH. Run: bash scripts/install-rokit.sh" >&2
  exit 1
fi

echo "rojo $(rojo --version)"
echo "selene $(selene --version)"
echo "stylua $(stylua --version)"
echo "lune $(lune --version)"

echo "== stylua =="
stylua --check packages games scripts

echo "== selene =="
selene packages games scripts

echo "== tests: packages/shared =="
lune run packages/shared/tests/run.luau

games=()
while IFS= read -r game; do
  [[ -z "$game" ]] && continue
  games+=("$game")
done < <(bash "$root/scripts/list-ci-games.sh")

if [[ "${#games[@]}" -eq 0 ]]; then
  echo "No game folders to build for this run."
  exit 0
fi

mkdir -p /tmp/rojo-builds

for game in "${games[@]}"; do
  echo "== rojo: games/$game =="
  count=0
  while IFS= read -r project; do
    [[ -z "$project" ]] && continue
    count=$((count + 1))
    safe=${project//\//-}
    rojo build "$project" -o "/tmp/rojo-builds/${safe}.rbxl"
  done < <(find "games/$game" -name '*.project.json' | sort)

  if [[ "$count" -eq 0 ]]; then
    echo "No Rojo project under games/$game" >&2
    exit 1
  fi

  if [[ ! -f "games/$game/tests/run.luau" ]]; then
    echo "Missing games/$game/tests/run.luau" >&2
    exit 1
  fi

  echo "== tests: games/$game =="
  lune run "games/$game/tests/run.luau"
done
