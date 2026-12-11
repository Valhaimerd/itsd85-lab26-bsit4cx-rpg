# Character selection, health bars, and loading plan

Approved solo implementation, 25 November 2026. The current route is singleplayer. Network synchronization and multiplayer loading are future work.

## 1. Make character selection untimed in solo

Use an explicit mode in `scripts/ui/character_selection_state.gd` and `scripts/ui/character_selection_preview.gd`. `scripts/stage1_entry.gd` opens the solo mode. Hide the selection timer plate in solo and label the confirmation button **Start**. A player can browse as long as they like. Start locks the chosen class and requests the load once. Loading failure or cancellation restores the selection with the same class previewed.

Reserve the 30-second selection timer, Ready/Unready, and the ready count for a multiplayer status plate. A multiplayer session with one current participant still uses its explicit mode. Keep the existing multiplayer conflict and timeout rules available in the local state tests. The host and synchronized player status require a real multiplayer session. The current local Host preview stops at map details.

- [x] Extend `tests/character_selection_state_test.gd` to check that advancing solo time past 30 seconds never locks a class or requests loading. Check that Start emits one assignment. Exercise the multiplayer timeout with the mode explicitly selected.
- [x] Confirm in the production solo route that the timer is absent, skill inspection still works, and Back from character selection returns to Map Selection.

## 2. Style the stat cards and player health bars

Show one row of four equal-width cards in the leather attributes panel. Use a tinted vertical gradient from a lighter top to a darker base, a thin beveled edge, and a brighter matching icon and number. Make the numbers larger than the surrounding lore. Use the existing Godot glyphs with tooltips and accessible labels. Let the cards share the available width with a small gap and reserve room for three-digit values and two-line lore at the minimum supported layout width.

| Attribute | Card face | Card edge | Icon and number |
| --- | --- | --- | --- |
| HP | `#1B2B1D` | `#486744` | `#ADD18F` |
| Movement Speed | `#203442` | `#476C84` | `#A9D8EE` |
| Magic Damage | `#30263A` | `#65527D` | `#C7B1DD` |
| Physical Damage | `#3A2A1E` | `#94613C` | `#F1BB84` |

The face and edge swatches are the inputs to the card gradient. Character Selection supplies its ink colors to `scripts/ui/combat_stat_icon.gd`. The shared player and party HUD in `scripts/ui/party_status_display.gd` uses a deep green HP fill (`#355D38`), pale values and a gold shield overlay. The shared encounter HUD uses red for boss HP (`#A8333B`) and amber for wave counts.

- [x] Extend `tests/character_selection_responsive_test.gd` to check four cards, stat order and values, icon color, hover labels, and lore bounds for all eight classes. Inspect desktop, compact 22:10 and tablet 4:3, and test simulated asymmetric safe areas.
- [x] Check `tests/warrior_party_status_test.gd` for partial health, full health, shields and downed status. Render the HUD over dark terrain and a simulated bright flash to check number contrast and the fill edge.

## 3. Report actual loading work

Reuse `scenes/ui/LoadingPreview.tscn` and its leather panel. Cycle through the three approved artworks across load attempts, with one image and one relevant gameplay tip per attempt. Keep the level, selected class and Scenario visible on the panel with the live task status. Artwork selection is independent of the load job and adds no wait. The three variants use the same layout and live status model.

| Artwork | Proposed tip |
| --- | --- |
| Forest Journey | Turn toward unexplored ground. Solid terrain blocks your view. |
| Root Shelter | Drop through one-way platforms to reach lower ground. |
| Ruined Sanctuary | A grounded Dash can interrupt a skill and give you room to reposition. |

`scripts/stage1_entry.gd` owns the loading sequence and feeds status to `scripts/ui/loading_preview.gd`. Each status lasts for the job it describes. Jobs may finish quickly or overlap. A determinate meter is appropriate only for a measured job, such as resource loader progress for the current request. Show a quiet activity indicator during work without a usable total. Multiplayer waiting can use a count of peers that have actually reported ready.

| Live status | Completion condition |
| --- | --- |
| Loading map assets | The threaded stage scene request succeeds and the required terrain, visual and audio resources load. |
| Preparing the selected character | The selected class's assets are available, its actor and animations initialize, and the camera and HUD are attached. |
| Preparing the encounter | Required scenario spawn and navigation data are ready, with the existing route fallback accepted where applicable. |
| Waiting for party | In a future networked session, the host receives loading completion from every participant in the locked roster. |

Separate stage preparation from gameplay start. Begin with the existing threaded map loader and inventory which selected-class sprite sheets, skill effects and HUD assets are still loaded synchronously through `scripts/ancient_forest_map.gd` and its actor scripts. Preload the identified heavy resources for the selected class, then instantiate and attach scene nodes on the main thread. Use frame boundaries between meaningful setup steps so the loading panel can paint. Measure startup on a cold load and on Retry before introducing more caching or batching.

`scripts/stage1_encounter.gd` currently prepares routes after entry. Give the terrain the physics registration needed for that work while gating player control, encounter clocks and spawns. Signal readiness after preparation and its fallback checks finish. Start the forest ambience, reveal the stage, and begin the Wave 1 opening only when gameplay starts. Menu audio can continue up to that handoff.

Enter solo play as soon as required work is ready and the scene transition can reveal it. The current post-load **Ready in 3s** belongs to the proposed multiplayer flow after all peers load. The in-arena Wave 1 timer is a separate gameplay step. Update the solo loading fixture so it waits for actual entry rather than advancing three seconds manually.

Offer Cancel before stage entry and a clear error on failure. A cancelled attempt restores the class preview and releases any staged scene. Ignore late completions from obsolete attempts, and ensure Retry works with a cached or still-finishing resource request. A multiplayer implementation needs authoritative ready counts, disconnect handling and the existing ability to unready before the synchronized start.

- [x] Exercise real map selection → character Start → loading → playable stage in `tests/stage1_selection_handoff_test.gd` and the existing solo encounter fixtures. Cover all class activation paths, fast and cold loads, invalid resource paths, cancellation and Retry. Confirm no loading path waits on an elapsed timer to complete.
- [x] Verify that input, encounter clocks, first spawns and forest audio begin after readiness, with synchronized countdown tests reserved for the multiplayer state model or a real session.
- [x] Render all three loading variants at desktop, 22:10 and 4:3. Check that title, task, tip and Cancel fit within the tested viewports. Physical-device safe areas and performance require device verification.

### Verification

The handoff passed for all eight classes in desktop Godot. The production flow checks covered cancellation during route preparation, Retry, returning to the map, and menu-to-forest audio. A local headless run measured 3.03 seconds from Start to playable on its first load and 2.71 seconds on same-class Retry, including the stage reveal. These are observations from this machine. Some headless runs reported a dummy texture or resource-cleanup diagnostic after or alongside passing assertions.
