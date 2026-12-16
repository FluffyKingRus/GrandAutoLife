# Town UI refactoring — after 053

Baseline: 053 release commit e32660b0bbac6b8a32376b5e5cddc505560e0d9a; town_ui.gd contains 2164 lines and 127 functions. This branch is not a release.

## Goal and constraints
Single screen implementation, one owner for state, no duplicate legacy renderer. Preserve UI appearance, existing scene/node contracts, controls, economy, scenario and saved data. No new game features or publish request in this branch. Do not mix gameplay fixes with pure extraction. Keep callbacks used by tests and neighboring modules as thin delegates until their callers are migrated.

## Stage 1
Extract inventory view and actions (storage_view.gd), quest panel (quest_view.gd), common settings/finance/reset (shared_view.gd), collection (collection_view.gd) and route generation/drawing (route_view.gd) from Locations. Keep town_ui.gd as coordinator and existing state owner for this step; use explicit host APIs, no new second state. Existing guide.gd and arrivals.gd remain routing/arrival sources.

Files: GodotProject/locations/scrapyard/town_ui.gd, GodotProject/ui/town/{storage_view,quest_view,shared_view,collection_view,route_view}.gd, .github/workflows/unified-ui.yml, this plan.
Skills: godot-gdscript, godot-nodes-scenes, godot-ui-control and headless testing, pinned Godot 4.7.2. Acceptance: unchanged visuals/actions, no duplicate implementations, import/save integrity, Web export/browser startup; test inventory selection/scroll, finance/settings/reset, quests/collection, first trip, arrival and route. Report diagnostic failures without masking them.

## Stage 2
Move map pins/projection and picking to a map UI module; split camera/tour, yard/assembly, driving transitions/arrival triggers and lifecycle from town_ui. Consolidate arrival proximity and routing rules; separate persistent game state from ephemeral presentation. Move tutorial goal selection and stage transitions to one gameplay module (not screen rendering). Preserve existing APIs until references verified. Plan a separate test of each migrated subsystem before merging.

## Known baseline issue
053 diagnostic town_loop_check: sale sound count differs from old absolute expected count. Investigate cue source and assert per-transaction behavior, do not silently disable test. 12 other gameplay tests passed, required build checks passed. Real driving/route and audio perception still require manual acceptance.

## Stage 2 implementation
Extract map rendering/picking, arrival and driving lifecycle, yard interactions and assembly screens. Centralize first-trip sequence and next goal in game/tutorial.gd, return action descriptors (not UI callbacks); town resolves descriptors to existing callables. Keep original state ownership and save schema. Correct diagnostic audio assertions to measure exact event deltas at dispatch, first sale, rejected sale and stock sale rather than a historical absolute cue count. No production publication from this branch.

## Stage 3 implementation
All remaining substantial screen and feature methods extracted into chrome, navigation, screens, intro, enterprise_controller, market_controller, vehicle_controller and activities. Locations keeps state, scene initialization, frame scheduling, cleanup and stable delegates. The old implementation is removed rather than duplicated. No scene path/name changes; no new game state or save migration. Stage 2 roof helper syntax corrected before this extraction. Acceptance remains full import, save integrity, gameplay regression, Web export, browser smoke; manual visual acceptance pending.

## Final boundary pass
Requirements: finish the three remaining cross-layer dependencies without changing gameplay. Map registration moves from Locations to map_view; world arrival zone detection and tunnel lookup move to the existing arrivals registry; post-sale lesson, acknowledgement, dealer referral, pending sentence and objective highlight selection move to tutorial. Preserve existing geometry, priority order, dialogue, save flags, physical stop checks and scene contracts. Keep public compatibility delegates intentionally; no shadow state or duplicate screen. No story.gd decomposition or release in this pass.
Files: town_ui.gd, map_view.gd, arrival_controller.gd, arrivals.gd, tutorial.gd, navigation.gd, existing town_loop/auto_trade tests, AGENTS.md. Skills: godot-gdscript, godot-nodes-scenes, godot-gdscript-headless-testing. Baseline ad99669: critical and gameplay jobs green (49874245670). Final acceptance: all existing checks plus referral idempotence, unrelated site rejection, buyer entrance detection and lesson acknowledgement. Manual driving/visual verification still requires publication.
