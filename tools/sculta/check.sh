#!/bin/sh
# Run from tools/sculta after generating the three GLBs.
set -eu
project=$(mktemp -d)
echo "Test project: $project"
mkdir -p "$project"/game "$project"/world/assets/fleet "$project"/locations/scrapyard
printf '[application]\nconfig/name="Economy fleet check"\n' > "$project/project.godot"
cp ../../GodotProject/game/fleet.gd "$project/game/"
cp ../../GodotProject/locations/scrapyard/salvage_sedan.glb "$project/locations/scrapyard/"
cp sedan.glb hatchback.glb nine.glb "$project/world/assets/fleet/"
cp verify.gd "$project/"
godot --headless --path "$project" --import > "$project/import.log" 2>&1
if grep -E 'ERROR:|SCRIPT ERROR:' "$project/import.log"; then exit 1; fi
timeout 45 godot --headless --path "$project" --script verify.gd > "$project/check.log" 2>&1
cat "$project/check.log"
test "$(grep -c ^PASS "$project/check.log")" = 6
