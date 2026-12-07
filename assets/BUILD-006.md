# GrandAutoLife — Build 006 art pack

Place `GrandAutoLife-runtime-assets.zip` in the repository root, next to `index.html`, to enable original artwork automatically for all GitHub Pages visitors. The archive is intentionally not included in this commit: the current GitHub connector cannot transfer the generated binary archive from the working container.

Alternatively, in the game click the graphics icon (▧) or the technical-graphics notice, then choose the same ZIP from device storage. Build 006 validates paths, CRCs and PNG headers, extracts in memory and caches the original ZIP in IndexedDB when available. It also supports a directly deployed `assets/manifest.json` with corresponding PNG files. No third-party image hosting is required. If no pack is available, the previous procedural graphics remain playable.

The 54 PNG textures are raster game art, not 3D meshes. Runtime art is prototype quality; direction/foot anchors, building footprints, visual depth, and logos need in-engine QA. The market is a preview, not a transaction system. On mobile, walking uses touch; keyboard arrows/WASD remain supported. Orientation layouts are adaptive and racing control preference is stored in the Garage menu.
