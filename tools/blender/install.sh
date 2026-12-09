#!/usr/bin/env bash
set -euo pipefail
version=4.5.11
archive="blender-${version}-linux-x64.tar.xz"
base="https://download.blender.org/release/Blender4.5"
temp="$(mktemp -d)"
trap 'rm -rf "$temp"' EXIT
cd "$temp"
# Official mirror service and listed mirrors. Validate checksum before extraction.
ok=0
for mirror in "$base" "https://mirror.blender.org/release/Blender4.5" "https://ftp.blender.org/release/Blender4.5" "https://mirror.clarkson.edu/blender/release/Blender4.5" "https://ftp.nluug.nl/graphics/blender/release/Blender4.5"; do
  rm -f "$archive" checksums.txt selected.sha256
  if curl -fL --connect-timeout 15 --max-time 45 --retry 1 "$mirror/blender-${version}.sha256" -o checksums.txt &&
     awk -v file="$archive" '$2 == file || $2 == "*"file {print}' checksums.txt > selected.sha256 &&
     test "$(wc -l < selected.sha256)" -eq 1 &&
     curl -fL --connect-timeout 15 --max-time 240 --retry 1 "$mirror/$archive" -o "$archive" &&
     sha256sum -c selected.sha256; then
    ok=1; break
  fi
done
test "$ok" = 1
dir="$HOME/.local/opt/blender-$version"
mkdir -p "$dir" "$HOME/.local/bin"
tar -xJf "$archive" -C "$dir" --strip-components=1
ln -sfn "$dir/blender" "$HOME/.local/bin/blender"
"$HOME/.local/bin/blender" --version | grep -F "Blender $version"
