# GrandAutoLife — art assets

Approved visual direction: concept 02, glossy stylized semi-realism, Russo Mafia character attitude, warm industrial light, fictional automotive brands.

## Layout

- `concepts/` — approved art references and promotional illustrations (not runtime sprites).
- `characters/player/` — hero, portraits, directional idle/walk frames.
- `characters/npc/grandma/` — first NPC, portraits and directional frames.
- `vehicles/wreck-001/` — first car, top/side/three-quarter views, condition variants.
- `environment/` — modular roads, buildings, scrapyard props, vegetation.
- `ui/` — icons, panels, HUD; shared assets for portrait and landscape.
- `atlases/` — optimized runtime sprite sheets and Phaser atlas metadata.

## Rules

Use lowercase kebab-case filenames and relative URLs. Keep master illustrations separately from runtime textures. Prefer transparent PNG for masters and lossless WebP/PNG for runtime as appropriate. Maintain consistent orthographic camera, light direction, scale, and foot/wheel anchor points. Character directions: n, ne, e, se, s, sw, w, nw. Use separate condition overlays/variants for cars; damage and paint must remain distinguishable. Use texture atlases after frame alignment and trimming; concept sheets are not animation-ready. Test both screen orientations. No real automotive badges or logos. Keep large source archives outside the Pages runtime.

Initial assets: player, grandma NPC, wreck-001. Binary images not uploaded yet.
