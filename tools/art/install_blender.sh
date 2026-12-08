#!/usr/bin/env bash
set -euo pipefail
version=4.5.11
archive="blender-${version}-linux-x64.tar.xz"
base="https://download.blender.org/release/Blender4.5"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
cd "$tmp"
curl -fL --retry 3 "$base/$archive" -o "$archive"
curl -fL --retry 3 "$base/blender-${version}.sha256" -o checksums.txt
awk -v file="$archive" '$2 == file || $2 == "*"file {print}' checksums.txt > selected.sha256
test "$(wc -l < selected.sha256)" -eq 1
sha256sum --check selected.sha256
mkdir -p "$HOME/.local/gal-blender"
tar -xJf "$archive" -C "$HOME/.local/gal-blender" --strip-components=1
"$HOME/.local/gal-blender/blender" --version | head -n 1
