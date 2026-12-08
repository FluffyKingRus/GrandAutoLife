# Blender production — Build 009
Original reference: sunny coastal image approved by Ruslan, 2026-12-08. Old junkyard.gd and its custom fence/soil shaders removed from main; history remains at Build 008. A new Level01 is authored independently in Blender. Runtime models: 2 Quaternius tree variants, 2 shrubs, 2 rocks (CC0 source unchanged), 1 original independent yard compound with named mesh objects (two open-window car bodies, 24 actual revolved tires, corrugated containers, wire fence, barrels, pallets, barriers, puddle, 1024px baked dirt map). Coordinate system metres, GLB Y-up. Models generated reproducibly from committed Python/source FBX before Web or Android export, not downloaded as external dependencies at game runtime. The editable BLENDs, material renders, texture PNGs and manifest are uploaded as gal-blender-review; runtime GLBs as gal-runtime-models. The Godot project requires the generated models folder before opening locally: run tools/art/build009.py with Blender as below, then copy runtime/*.glb to GodotProject/assets/models/generated/. No old yard geometry fallback. Actual visual match not assumed: inspect all rendered previews and mobile game before artistic approval. Imported nature models may need further material/shape iteration; large terrain cliffs, clouds, roads and roadside props are unchanged in this pass. Truck navigation, lowered curb, gameplay interactions and future levels not yet implemented.

Local production (from repo root):
\n```sh
blender --background --factory-startup --python-exit-code 1 --python tools/art/build009.py -- --repo "$PWD" --output "$PWD/build/art"
mkdir -p GodotProject/assets/models/generated
cp build/art/runtime/*.glb GodotProject/assets/models/generated/
```
