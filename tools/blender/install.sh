#!/usr/bin/env bash
set -euo pipefail
version=4.5.11
archive="blender-${version}-linux-x64.tar.xz"
base="https://download.blender.org/release/Blender4.5"
temp="$(mktemp -d)"
trap 'rm -rf "$temp"' EXIT
cd "$temp"
curl -fL --retry 3 "$base/$archive" -o "$archive"
curl -fL --retry 3 "$base/blender-${version}.sha256" -o checksums.txt
awk -v file="$archive" '$2 == file || $2 == "*"file {print}' checksums.txt > selected.sha256
test "$(wc -l < selected.sha256)" -eq 1
sha256sum -c selected.sha256
dir="$HOME/.local/opt/blender-$version"
mkdir -p "$dir" "$HOME/.local/bin"
tar -xJf "$archive" -C "$dir" --strip-components=1
ln -sfn "$dir/blender" "$HOME/.local/bin/blender"
"$HOME/.local/bin/blender" --version | grep -F "Blender $version"
