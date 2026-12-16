# Unified UI migration after 051

Scope: production career scene, not a visual redesign. One screen for each shared menu; preserve identity editor, driving cockpit and saved data. No backpack in driving HUD. Settings, finances and reset confirmation now use the same Locations framework; notification shortcut opens real registry messages, tasks and inventory use existing screens, currency buttons use existing information banner. Full-screen cockpit menus require stopping and leave the car parked, as the existing profile route did. No new economy or save format.

Files: town_ui.gd, cockpit.gd, hud.gd, town_loop_check.gd. Acceptance: actual menu route, only one visible UI, safe stop, cancellation, same source data, settings/finance back to origin, existing profile and save flows unaffected. Skills used: Godot GDScript, Control UI, game UI/UX, headless testing, scene structure (pinned project references from the previous audit).

Legacy fallback in main.tscn is still used by standalone diagnostics; do not physically remove old helpers until those tests are migrated and full reference audit is complete. This step makes old page rendering inaccessible in career, not a claim that every legacy function is gone. No release without explicit approval.
