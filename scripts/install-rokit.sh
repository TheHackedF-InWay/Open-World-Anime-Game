#!/usr/bin/env bash
# Installs Rokit 1.2.0 and the tools pinned in rokit.toml.
set -euo pipefail

version="1.2.0"
root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
cd "$root"

os=$(uname -s | tr '[:upper:]' '[:lower:]')
arch=$(uname -m)
case "$os" in
  linux) platform="linux" ;;
  darwin) platform="macos" ;;
  *)
    echo "Install Rokit ${version} from https://github.com/rojo-rbx/rokit/releases/tag/v${version}" >&2
    exit 1
    ;;
esac
case "$arch" in
  x86_64 | amd64) cpu="x86_64" ;;
  arm64 | aarch64) cpu="aarch64" ;;
  *)
    echo "Unsupported architecture: $arch" >&2
    exit 1
    ;;
esac

asset="rokit-${version}-${platform}-${cpu}.zip"
url="https://github.com/rojo-rbx/rokit/releases/download/v${version}/${asset}"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

curl -sSfL "$url" -o "$tmp/rokit.zip"
unzip -q "$tmp/rokit.zip" -d "$tmp/unzip"

bin=$(find "$tmp/unzip" -type f -name rokit -print -quit)
if [[ -z "$bin" ]]; then
  echo "Rokit binary not found in $asset" >&2
  exit 1
fi

install_dir="$HOME/.rokit/bin"
mkdir -p "$install_dir"
install -m 755 "$bin" "$install_dir/rokit"

export PATH="$install_dir:$PATH"
rokit install --no-trust-check

if [[ -n "${GITHUB_PATH:-}" ]]; then
  echo "$install_dir" >> "$GITHUB_PATH"
fi

echo "Installed Rokit ${version} and tools from rokit.toml into $install_dir"
