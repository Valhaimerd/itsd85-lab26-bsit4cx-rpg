# HUD Opacity and In-Game Options Implementation Plan

**Execution workflow** · Use `superpowers:executing-plans` and work through the checkboxes in order.

**Goal** · Add a HUD Opacity slider to the main menu and make both FPS and HUD Opacity editable from in-game Options.

**Architecture** · Keep the two existing Godot Options panels and their slider art. Share the preference values and file writes through a small GDScript helper. Apply opacity to the local gameplay HUD roots when the stage is created and when the in-game slider changes.

**Tech stack** · Godot 4.7, GDScript, `HSlider`, `ConfigFile`.

**Design** · The request and follow-up confirm which sliders appear. The attached screenshots supply layout and styling references. The range, default and HUD coverage below are proposed defaults.

## Global constraints

- Main menu order is Music, Sound, FPS, HUD Opacity, Name and Apply. In-game order is Music, Sound, FPS, HUD Opacity and Back. Each slider matches the Music and Sound track length in its own panel.
- FPS uses the existing 30–120 cap in 1 FPS steps and defaults to 120. Both panels update `Engine.max_fps` immediately.
- HUD Opacity uses 25–100% in 1% steps and defaults to 70%, the current alpha of the affected HUD roots. In-game Options previews the change live behind the modal. HUD Opacity and FPS save immediately, like audio. Apply in the main menu saves the player name. Back returns to the in-game Menu.
- Opacity affects movement and attack sticks, skill and utility buttons, cooldown and charge indicators, party health and status, and wave and boss panels. The Menu launcher, modal, dimmer, world vignette, world-space aim guides, party chat and LAN latency readout use their own appearance. The opacity setting changes visual alpha alone. Touch bounds, focus and animation timing use their existing paths.
- Preferences are local to the device. Solo Options stays paused, with the sliders active. Host and guest Options keep the match running and keep gameplay input blocked locally.

## Review focus

- A legacy settings file without HUD Opacity opens at 70%. Editing one option preserves audio, player name, FPS and any unrelated keys already saved.
- A setting changed in-game appears when the main menu reopens, even if its previous instance stayed alive while the match ran.
- At minimum opacity, a player can still find the Menu launcher and use HUD controls after resuming.
- A boss-panel fade combines with opacity through separate parent and child alpha values. Resuming or entering the next attempt keeps the chosen opacity.
- Keyboard focus reaches both new in-game sliders and returns from Options. The main-menu name field and Apply fit above the mobile keyboard.

## Task 1 · Save both preferences and add the main-menu slider

**Files** · Create `scripts/ui/ui_settings.gd`. Modify `scripts/ui/menu_flow.gd` and `tests/options_adaptive_test.gd`.

**Interfaces** · The helper exposes `DEFAULT_PATH`, FPS bounds and default, and opacity bounds and default. Use `load_settings(path: String) -> ConfigFile`, `read_max_fps(config: ConfigFile) -> int`, `read_hud_opacity(config: ConfigFile) -> float` and `save_value(path: String, section: String, key: String, value: Variant) -> Error`. Keep `video/max_fps` as an integer and store opacity as a fraction at `ui/hud_opacity` in `user://bebu_ui_settings.cfg`.

- [x] Extend `options_adaptive_test.gd`. Assert that `SettingsBody/HudOpacitySlider` matches the Music, Sound and FPS track geometry, starts at `0.70`, advances by `0.01` with keyboard input and shows the corresponding percentage. Seed a legacy config and verify that reopening after an external settings write shows the new values and that an audio or name edit preserves them and an unrelated key. Check how the reader clamps numeric out-of-range values and falls back for nonnumeric values.
- [x] Run the test and confirm the opacity assertions fail before implementation. Add the helper with numeric type and finite-value validation. Load the current file before a save, allow a missing file, and report other load or save errors through the existing UI error paths.
- [x] Extend the existing slider row styling and focus loop in `_open_options()`. Keep the 454-unit track, place the HUD Opacity label and percentage in the existing caption column, move Name, the hint, divider and Apply down by one 58-unit row, and increase `OPTIONS_SIZE.y` from 510 to 568. Use the existing safe-area and keyboard fit calculation.
- [x] Load persisted audio and video values on startup and read the current preferences when building Options. Route menu audio, FPS, opacity and name writes through fresh read-modify-write so a retained main menu cannot overwrite in-game changes. Keep live slider behavior and the existing name validation and write-error feedback.
- [x] Rerun `options_adaptive_test.gd` and check for `OPTIONS_ADAPTIVE_OK`. Verify every row, the hint and Apply fit at desktop and narrow sizes and with the simulated on-screen keyboard.

## Task 2 · Add in-game sliders and wire live HUD opacity

**Files** · Modify `scripts/ui/in_game_overlay.gd`, `scripts/ancient_forest_map.gd`, `scripts/ui/warrior_skill_hud.gd`, `scripts/ui/warrior_encounter_qa.gd`, `tests/stage1_menu_test.gd` and `docs/in_game_overlay.md`.

**Interfaces** · Reuse the Task 1 helper. In `in_game_overlay.gd`, expose `hud_opacity: float` and `hud_opacity_changed(opacity: float)`. Add `set_hud_opacity(opacity: float) -> void` to both HUD scripts. The shared stage assigns its `ui_settings_path` to the overlay before adding it and then connects the local HUD nodes. Keep `restore_audio()` and the existing in-game Options view routing so the combined preview still works.

- [x] Extend `stage1_menu_test.gd` to seed a unique settings path before `activate_character()`. Assert the saved cap and opacity apply on entry. Open Menu then Options while solo is paused. Assert all four sliders are editable and the tracks match. Set FPS to 96 and opacity to 25%, then verify the caps, readouts, HUD alphas and saved values change immediately. Assert the encounter's inner fade alpha remains independent and the Menu launcher remains visible and usable at 25%.
- [x] Exercise Back, Resume, reopen and a new stage instance with the same temporary settings. Check that both values restore. Exercise host and guest overlay roles with the temporary config and verify Options leaves the tree running, emits the existing input-block signal, and releases it on close. Restore global test state and remove the temporary config. Run the test and confirm it fails on missing in-game controls before implementation.
- [x] Generalize the in-game slider builder to take a range, step, initial value, value formatter and change callback. Keep the 1000-unit track and four 180-unit row hit targets within the existing Options panel. Align captions and readouts, use focus order Music, Sound, FPS, HUD Opacity and Back, and keep Back and Escape navigation. Use `slider.ratio` for the fill so nonzero slider minima display correctly. Apply the FPS cap immediately and emit opacity changes directly while solo is paused. Route all slider writes through the shared preference helper.
- [x] In `ancient_forest_map.gd`, wire the two setters when creating the local actor UI used by both solo and LAN. Apply the overlay's loaded opacity as soon as both HUDs exist. Modulate only the shared skill HUD's existing `hud` root and the encounter panel's `hud_tint` parent. Keep encounter fades on the inner panel and use the existing stage input gates. Document the saved options and affected HUD in `docs/in_game_overlay.md`.
- [x] Run the focused and regression checks below. Visually inspect the two Options dialogs at 1584 × 720, 960 × 540 and 1024 × 768. Verify mouse or touch dragging, keyboard focus and arrow keys, live HUD preview, and modal layering. On two LAN clients, change guest FPS and opacity and verify that the host's settings and match continue independently.

## Verification commands

From the game project root, run each script with the installed Godot console.

```powershell
$hudPlanGodot = 'C:/Tools/Godot/Godot_v4.7.2-stable_win64_console.exe'
& $hudPlanGodot --headless --path . --script res://tests/options_adaptive_test.gd
& $hudPlanGodot --headless --path . --script res://tests/stage1_menu_test.gd
& $hudPlanGodot --headless --path . --script res://tests/stage1_hud_test.gd
& $hudPlanGodot --headless --path . --script res://tests/mobile_movement_hud_test.gd
& $hudPlanGodot --headless --path . --script res://tests/lan_match_authority_test.gd
```

Check for zero exits and the corresponding `OPTIONS_ADAPTIVE_OK`, `STAGE1_MENU_OK`, `STAGE1_HUD_OK`, `MOBILE_MOVEMENT_HUD_OK` and `LAN_MATCH_AUTHORITY failures: 0` markers. Record desktop and mobile input checks and any remaining physical device or LAN coverage separately.

## Implementation verification

- Both focused tests failed on the original missing controls and passed with the feature in place. The main menu flow, adaptive menu, stage HUD, mobile movement HUD and LAN authority checks also reached their pass markers.
- Both Options panels rendered at 1584 × 720, 960 × 540 and 1024 × 768. Tab navigation made the focused slider handle visibly brighter. Pointer dragging updated the gameplay HUD behind the in-game menu from 70% to 25%.
- Two separate Godot processes joined over LAN loopback. The guest changed FPS and opacity while its gameplay input was blocked. The host continued running and kept its own cap and opacity.
- Godot editor import completed. Some automated runs emitted audio resource leak diagnostics at shutdown, a behavior also observed during baseline checks. Physical-device input remains unverified. The standalone QA overlay demo has its own HUD. Live opacity was checked on the production Ancient Forest HUD.
