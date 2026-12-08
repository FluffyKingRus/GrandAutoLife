#!/usr/bin/env bash
set -euo pipefail
version=4.7.2
base="https://github.com/godotengine/godot-builds/releases/download/${version}-stable"
temp="$(mktemp -d)"
trap 'rm -rf "$temp"' EXIT
cd "$temp"
curl -fL --retry 3 "$base/Godot_v${version}-stable_linux.x86_64.zip" -o editor.zip
curl -fL --retry 3 "$base/Godot_v${version}-stable_export_templates.tpz" -o templates.tpz
unzip -q editor.zip
mkdir -p "$HOME/.local/bin" "$HOME/.local/share/godot/export_templates/${version}.stable"
install -m 755 "Godot_v${version}-stable_linux.x86_64" "$HOME/.local/bin/godot"
unzip -q -j templates.tpz 'templates/web*' 'templates/android_debug.apk' 'templates/android_release.apk' 'templates/version.txt' -d "$HOME/.local/share/godot/export_templates/${version}.stable"
"$HOME/.local/bin/godot" --headless --version | grep -F "${version}.stable"
