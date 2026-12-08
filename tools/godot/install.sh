#!/usr/bin/env bash
set -euo pipefail
version=4.7.2
base="https://github.com/godotengine/godot-builds/releases/download/${version}-stable"
temp="$(mktemp -d)"
trap 'rm -rf "$temp"' EXIT
cd "$temp"
curl -fL --retry 3 "$base/Godot_v${version}-stable_linux.x86_64.zip" -o editor.zip
echo "cadd3204e728a35d3f13adb7fd0d7902636b79f6b95c40c265eb73b6c35329e4  editor.zip" | sha256sum -c -
unzip -q editor.zip
mkdir -p "$HOME/.local/bin"
install -m 755 "Godot_v${version}-stable_linux.x86_64" "$HOME/.local/bin/godot"
"$HOME/.local/bin/godot" --headless --version | grep -F "${version}.stable"
# Export templates are optional; no build is produced by installation.
if [[ "${1:-}" == "--templates" ]]; then
  curl -fL --retry 3 "$base/Godot_v${version}-stable_export_templates.tpz" -o templates.tpz
  echo "f298490b8d44d934be425a5a65a51bf15f422428b229a06a6e11d9ffea248011  templates.tpz" | sha256sum -c -
  dir="$HOME/.local/share/godot/export_templates/${version}.stable"
  mkdir -p "$dir"
  unzip -oq -j templates.tpz 'templates/*' -d "$dir"
fi
