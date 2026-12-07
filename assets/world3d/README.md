# Build 014 — real 3D asset integration
This is an isolated playable vertical slice, NOT a completed recreation of the reference. No baked scene image. Real GLB meshes and local PBR maps. Existing saves and Build 013 remain available.

## Provenance
- Poly Haven (CC0): https://polyhaven.com/a/old_tyre, https://polyhaven.com/a/rusted_wheel_rim_01, https://polyhaven.com/a/barrel_03, https://polyhaven.com/a/Barrel_01, https://polyhaven.com/a/wooden_crate_02, https://polyhaven.com/a/covered_car, https://polyhaven.com/a/portable_generator, https://polyhaven.com/a/street_lamp_01, https://polyhaven.com/a/rusty_corrugated_iron. Optimized GLB/WebP copies imported byte-for-byte from https://github.com/cktang88/3d-fps/tree/main/public/assets (source README explicitly identifies the selected assets as CC0). No other game code imported.
- ambientCG (CC0): Ground110, Asphalt031 (https://ambientcg.com), optimized WebP copies from the same mirror.
- Quaternius (CC0): modular men Casual and Worker, animated animals ShibaInu; copies from https://github.com/trebeljahr/quaternius-showcase/tree/main/public/glb; temporary character/animal style, not final artistic approval.
- Three.js r170 MIT, including GLTFLoader, BufferGeometryUtils and meshoptimizer decoder (MIT notices in source); vendored locally from official release tag r170.
- manifest.json stores exact Git blob hashes. Assets have independent names, meters-based scene coordinates, distinct collision and interaction data. Ground/road/fence are purpose-built mesh surfaces with PBR textures rather than image backgrounds.

## Acceptance and scope
Collect one tire from the tire pile and one rim from the rim pile; carry each to the assembly point. Actual mesh disappears from pile and appears in carried state and at the assembly position. Save state is separate from previous builds. Real skinned dog uses source idle/walk animations. Hero uses provisional procedural skeletal locomotion and digging (not a finished character animation). Wheel test is not a full car. Full coastal terrain, workshop, crane, modular sedan, real traffic and vehicle mechanics are NOT included here. Do not approve final art based only on CI.
