# In-game menu and modifier overlay

`res://scenes/ui/in_game/InGameOverlay.tscn` is a reusable in-game menu overlay. Its reusable artwork is imported under `res://assets/ui/`; source art remains unchanged. It is not a complete HUD, stage controller or multiplayer implementation.

## Session integration

- Call `configure_session("solo")`, `configure_session("host")`, or `configure_session("guest")` from the actual session owner before opening a menu or supplying modifiers. The default is solo. It returns false for an invalid role or when an overlay is open. Changing role clears old modifier data.
- Solo menu ownership pauses and resumes the tree without unpausing a tree that was already paused. Host and guest menus leave the tree running. Game objects that must update while paused need an appropriate Godot process mode.
- Connect `overlay_changed(is_open)` to suppress local movement, attack and HUD touch input while a modal is open; restore input on close. Do not pause the online world. The HUD demo wrapper demonstrates touch blocking; the current Paladin test controller does not yet gate keyboard input.
- Connect `quit_requested(role)` to the stage/session owner. Only a confirmed Quit Stage emits the signal. Without a listener the overlay reports that exit is not connected. Ancient Forest connects this signal to the solo return to map selection. Guest leave and host disband belong to the session owner.
- Music and Sound apply to the `Music` and `SFX` AudioServer buses. FPS applies a frame cap of 30–120 in 1 FPS steps and defaults to 120.
- HUD Opacity uses 25–100% in 1% steps and defaults to 70%. Ancient Forest applies the saved value on entry and uses `hud_opacity_changed(opacity)` to preview edits on the local controls, party health and status, and encounter panels while Options is open. The Menu launcher and modal use their own opacity.
- In-game Control Size scales the movement and combat controls and their touch areas from 85–115%. The default, Auto, fits the safe area and caps automatic growth on large displays. Party health, status effects, and encounter bars scale separately. Resizing releases held touch gestures.
- Both Options panels save slider changes immediately to the local `user://bebu_ui_settings.cfg`. In-game Back returns to the Menu. Main-menu Apply saves the player name.

## LAN presentation

World nameplates and party health rows display the lobby’s colored seat badge before each player name. World tags stay attached to the character and may overlap. A teammate’s world sprite, nameplate, revive marker and character light follow the local player’s perception. Party health rows remain visible as teammates move out of view.

The host scrolls the map list and chooses the map. In Map Details, guests can scroll the monster roster and inspect monster portraits and difficulty information. The host controls the difficulty slider and Select.

The guest encounter HUD follows the host’s wave and boss state. When gameplay resumes after Leshen’s awakening or death cinematic, the panel displays his current and maximum health and the remaining enemy count.

## Screen transitions

The shared HUD transition applies when switching between the main menu, map selection, character selection, loading, gameplay and results. It fades to black over 0.18 seconds, plays `change flow.wav` on the SFX bus at the swap, then reveals the new screen over 0.50 seconds after its first rendered frame. It also covers Back, Retry and confirmed Quit Stage when they leave the current screen. Main menu subpages, map details, and local pause, Options, and confirmation panels use their normal controls and click sounds.

## Modifiers

For an actual host or guest session, call `set_modifiers(items, player_count)` with an `Array[Dictionary]` supplied by the session owner. Each item requires nonempty `id`, `name` and `description`. Player count must be 2–4, match the number of entries and have unique IDs. Invalid data returns false and leaves the prior results unchanged. This UI does not choose results, enforce incompatible combinations, synchronize them or apply gameplay effects.

Call `show_modifiers()` at the appropriate point in the real flow; it reveals the supplied entries sequentially. `modifier_reveal_closed` emits once when the first reveal is acknowledged. A Modifiers button remains available for review; `clear_modifiers()` clears the data. A slot-machine animation, actual status icons, synchronized readiness, countdown ordering and gameplay effects are still open.

## Local previews and checks

`res://tests/in_game_overlay_20261117/combined_preview.tscn` combines the approved HUD demonstration with the overlay and explicitly illustrative host modifier entries. It does not connect real combat or networking. Run it with `-- --combined-smoke` for desktop input, solo/online role behavior, audio persistence and modifier checks. The HUD demo loads some source images using absolute workspace paths and has export warnings, so it is not a portable production HUD.
