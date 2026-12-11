# Multiplayer UI Flow Through Map Details — Draft Plan

**Goal:** Connect the main menu and multiplayer host-preview UI through map details, using `res://scenes/Main.tscn` as the application entry point.

**Architecture proposal:** Main owns one current screen and temporary selection state; existing UI scenes emit navigation events. Preserve the existing Paladin test scene under a clearly named QA scene and verify references before replacing Main. Set the project main scene only when the new flow is ready. The lobby is currently a preview, not a networked session.

**Tech stack:** Godot 4.7, GDScript, existing UI scenes and SFX system.

**Source:** `C:/Users/Valhaimerd/Desktop/resources/arena-platformer-foundation/GAME-FOUNDATION.md`, selection-flow section.

**Decisions still needed:** Whether this milestone uses a clearly labelled local host preview or includes real networking, and how map access is handled before solo progress exists. The recommended first milestone is a local host preview with an explicitly labelled test access override that never saves solo progress. Actual lobby discovery, joining and synchronized player state require separate design and implementation. Do not present mock players or simulated lobby state as connected multiplayer.

## Proposed sequence

Main menu → Multiplayer → Host → lobby preview → Start → map selection → map details. Join opens the existing browser and reports that discovery is unavailable until actual networking exists. Back from map details returns to map selection; Back from map selection returns to the lobby. Keep the selected map when navigating backward where it remains valid. This milestone stops at map details; character selection, loading and gameplay are not connected. Select on map details should clearly indicate that the next step is not connected yet.

## Constraints

- Preserve approved layouts, existing UI click sounds, individual F6 preview scenes, and QA functionality.
- Host selection is limited by host solo-clear progress in the actual game. Do not silently invent saved progression or claim a host has cleared a stage. Resolve preview access before implementation.
- Keep pause/input and state changes owned by the active flow, with no duplicate transitions or background screens capturing input.

## Implementation tasks after decisions and approval

1. Audit references to `scenes/Main.tscn`, preserve the existing Paladin fixture in a dedicated QA scene, and verify it still opens. Add the root flow controller to Main; set `run/main_scene` to it. Verify F5 opens the intended main menu and F6 previews still work.
2. Make existing menu navigation expose host-lobby and Start events. Keep Host preview visibly local and retain truthful Join/search status. Preserve Back, Options and existing SFX.
3. Connect lobby → map selection → map details using explicit signals. Remove or bypass scene self-navigation only when a parent controller owns the flow, preserving standalone preview behavior. Store the selected map across Back/forward transitions. Confirm locked-stage restrictions or an explicitly labelled test override before implementation.
4. Keep map details as the endpoint. Its Select action indicates that character selection is not connected in this milestone, without navigating to it or starting gameplay.
5. Add focused automated flow tests covering forward and Back navigation, retained map choice, unavailable Join and next step, scene lifecycle, repeated navigation and isolated scene previews. Test in Godot at 1584 × 720 and 1280 × 800, plus a visual walkthrough, audio behavior, and F5/F6. Report device, multiplayer and network limitations accurately.
