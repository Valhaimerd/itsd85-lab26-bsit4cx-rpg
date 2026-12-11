# Ancient Forest LAN Multiplayer Implementation Plan

**Status** · Implemented and tested over desktop LAN loopback. Physical Android verification is pending. · 25 November 2026

The [LAN stability and HUD follow-up](2026-11-25-lan-stability-and-hud.md) supersedes the original modifier flow, loading controls, and manual-only discovery described here.

**Goal** · Two phones host and join an Ancient Forest co-op match over Wi-Fi or a phone hotspot, play together through Leshen, and see the same result.

**Architecture** · Use the host phone as the Godot ENet server and gameplay authority. Keep session state across scenes. Reuse the map, character, loading and arena screens with multiplayer bindings.

**Specification** · The flow below supersedes the older mock lobby flow where they overlap. [Previous UI draft](2026-11-23-multiplayer-ui-flow-draft.md)

## Lab scope

| PDF requirement | Delivery |
| --- | --- |
| Phase 5 Option A, pp. 16–20, and R7–R8, p. 3 | Two phones in a full live match using home/classroom Wi-Fi or a phone hotspot. Both see the result. Show a recoverable error when the host is unreachable. |
| Submission evidence | Record a full two-phone match and result, document the device matrix, and include the installed build and repository with the submission. The overview uses “against another player” while R7 and Phase 5 describe a shared live match. Confirm the co-op interpretation with the instructor if that wording is graded literally. |

This milestone covers LAN co-op on Ancient Forest and uses the existing Scenario progression. Internet matchmaking is deferred to a future plan. [ITSD 85 lab assignment](<C:/Users/Valhaimerd/Desktop/resources/ITSD 85 Lab Mobile Game with Level Progression and Offline Online Multiplayer.pdf>)

## Tools and test setup

- **Game networking.** Use Godot 4.7.2's built-in `ENetMultiplayerPeer` and `MultiplayerAPI`. Both roles run the same build. The hosting phone runs the ENet server on UDP **7777** and the others join its local IPv4 address. Godot MCP can help with editor QA. The installed APK handles hosting and joining itself. [Godot high-level multiplayer](https://docs.godotengine.org/en/4.7/tutorials/networking/high_level_multiplayer.html)
- **APK build.** The development PC has Godot 4.7.2, matching Android export templates, a configured JDK and Android SDK, and `adb` within the SDK. The signed ARM64 debug APK targets SDK 36 and includes `INTERNET`. If the build later targets SDK 37 or higher, add the Android local-network permission handling required for direct LAN connections. [Godot Android export](https://docs.godotengine.org/en/4.7/tutorials/export/exporting_for_android.html) · [Android local network permission](https://developer.android.com/privacy-and-security/local-network-permission)
- **Devices and network.** Gather two ARM64 Android phones for the first real match. Test once on shared router Wi-Fi and once with a phone hotspot, using the same APK on both devices. Use four phones for an all-mobile full-party pass, or include desktop instances to verify three- and four-peer protocol behavior with two phones. Begin the Dim match with a fresh host save.
- **Development checks.** Use two Godot instances on loopback for quick tests. Use `adb install` and `adb logcat` through the Android SDK if USB installation or phone logs are needed. Test on a Wi-Fi network that allows clients to reach each other. If a guest network isolates clients, verify the error and retry using a hotspot with peer connectivity.

## Player flow

| Screen | Host | Guests |
| --- | --- | --- |
| Multiplayer lobby | Choose **Host**, see and copy the local address, then open the map list once at least one guest joins. The lobby shows four labeled, color-coded seats. | Choose **Join**, enter the host's local IP, and see the same **P1–P4** seats and occupants. **Leave Party** is always available before play. |
| Map list | Choose the map card. The Details screen opens on every phone. | Follow the host's screen. A guest tapping the Ancient Forest card may request that the host open Details for the room. |
| Map details | Use **Back**, set **Scenario**, and confirm **Select**. | Inspect monster and Leshen portraits and scroll the roster locally. Portrait pop-ups close locally. Scenario shows the host's current selection and lock states in read-only form. |
| Character selection | Choose and lock their own class. The host's session clock starts at 45 seconds. | Choose and lock their own class. See party seat status, locked classes and the same time remaining. |
| Countdown | The confirmed party sees **5 → 4 → 3 → 2 → 1 → 0** at center with a quick fade between numbers. At zero, use the main navigation fade into Loading. | Same countdown and scene fade. |
| Loading | See local progress and each player's readiness. Once everyone is ready, schedule the main navigation fade into the arena. | See local progress and the same readiness list. Stay on Loading until the host schedules the arena fade. |
| In game and results | Run the shared encounter and publish the result. Offer host-controlled **Retry** or **Return to Lobby**. | Play their own character with their own camera, touch controls, HUD and perception. See the shared result and can leave the party. |

### Lobby and map rules

- Start with direct local IPv4 on UDP port **7777**. Show the host IP and instructions to join the same network. Give distinct status messages for invalid address, unreachable host after five seconds, full room, incompatible build and a host ending the session. Guests can edit the address and retry. Automatic discovery can follow once manual joining works on both network types.
- Put a readable badge on each existing lobby seat card. Reuse the Character Selection preview's `Player 1 Badge Source.png` through `Player 4 Badge Source.png` and its existing crop and style settings. **P1 is burgundy, P2 is navy blue, P3 is olive green, and P4 is warm brown.** Keep the `P#` text visible for identification by number. Show the player name and the **Host** label where applicable. Vacant seats keep their badge and show **Open** with the existing muted seat treatment.
- Reserve **P1** for the host. Assign each guest the lowest open seat on admission. Keep the seat fixed in the host's roster snapshot until the player leaves. The snapshot uses a zero-based seat index to look up badge artwork. The UI displays **P1–P4**. If P2 leaves while P3 remains, P3 stays P3 with the same badge. The next guest admitted to the lobby can fill P2.
- Plan for **2–4 players**, including the host. Prove two first. Accept joins through Map Details. A late guest receives the current screen, participants and Scenario. Confirming the map freezes new joins for that match. A departure before countdown releases the affected seat and class. Return to the lobby if fewer than two remain. Reopening the room admits replacements from the lobby.
- Ancient Forest Dim is available to a fresh host. Solo and hosted clears share the host's Scenario progression. A Dim clear unlocks Dark, and a Dark clear unlocks Pitch Black. Apply the new unlock in the current room as soon as it saves. Guests play the host's selected Scenario and retain their own unlocks.
- Accept a guest's Ancient Forest browse request during Map List. It carries only the map ID. A host transition closes any open portrait pop-up. Update the roster and Leshen stats immediately when Scenario changes.
- Reuse the existing Monsters/Boss panels, Scenario slider artwork, lock icon and roster scrollbar. Add only the controls and status text needed for LAN.

### Character selection and countdown

- Start the **45-second** deadline when the host enters Character Selection. Each party member can preview supported classes and reserve one with **Ready**. The first valid lock the host processes wins a contested class. The other seat stays unready with clear feedback. Players may unready while selection is open.
- When all seats ready early or selection time reaches zero, freeze the roster and locks. At timeout, preserve existing locks, assign available hovered choices by seat order, then fill unassigned seats from the free classes in displayed order. A departure during selection keeps the original deadline when at least two players remain. Recheck readiness against the remaining seats.
- Proposed timing gives the party up to **45 seconds to choose plus five seconds after locks**. All seats ready early starts the five seconds immediately. Keep the top timer until locks are final, then dim the selection screen and fade each centered numeral. At **0**, start the existing `HUDTransition` fade and switch to Loading at full black. Use one host deadline so a late update never restarts the countdown.
- Use the lobby's assigned seat numbers for the Character Selection badges and the timeout order. The preview currently derives badge number and color from each player's array position. Use the explicit seat number for LAN so gaps in the roster preserve badge identity. The Ready action affects only the sending player's seat and is separate from previewing a class.

### Loading, start and recovery

- Freeze a match configuration with map ID, Scenario, the seat, peer and class for each player, protocol revision and attempt ID. Request the stage and all selected class resources on every phone. Build the local arena behind Loading and mark each phone **Ready** after its scene, actors, camera and HUD can start. The host also completes the existing spawn and navigation preparation.
- Show map, Scenario, local class portrait and load percentage alongside a compact roster with **Loading**, **Ready** or **Failed**. If local loading finishes first, show **Waiting for party**. Derive progress from actual resources and scene preparation. Send roster status changes when they occur.
- Reuse `HUDTransition` for the main navigation from Map Selection into Character Selection, from the countdown into Loading, and from Loading into the stage. Preserve the existing fade timing and sound. Bring up Loading under black and show progress during the reveal. Run resource preparation in the background so loading time cannot hold the screen black.
- Once every peer acknowledges scene readiness for this attempt, schedule the Loading-to-stage fade on all phones. Reveal the prepared stage with controls, combat and spawns held. After the fade, each player reviews the shared modifiers and presses Continue. The host schedules one authoritative start when all players finish. Keep the single visible five-second countdown before Loading.
- A guest leaving or a preparation failure before gameplay cancels the unstarted attempt. The proposed **60-second** timeout starts when entering Loading and covers preparation and the stage reveal. Show the cause and return remaining peers to the lobby. Ignore old attempt callbacks. Host departure closes the session and gives guests a clear return route. Guests who leave an active match are removed, and survivors can continue under the locked configuration. Initial sessions support no mid-match joining, reconnect handoff or host migration.

## Implementation milestones

Each milestone adds the listed focused regression tests and runs them after integration. The proposed method signatures define the handoff between tasks. Follow existing SceneTree test patterns. For headless checks, run `godot --headless --path . --script res://tests/<test>.gd` with the project's Godot executable.

### 1. Establish a real LAN lobby

**Files** · Add `scripts/multiplayer/lan_session.gd`, `scripts/ui/player_badge_style.gd` and `tests/lan_session_test.gd`. Update `project.godot`, `export_presets.cfg`, `scripts/ui/menu_flow.gd`, `scripts/ui/main_flow.gd`, `scripts/ui/character_selection_preview.gd` and the host/join panels in the existing menu scenes.

- [ ] Register `LanSession` at a stable node path. Expose `host_room(port: int) -> Error`, `join_room(address: String, port: int) -> Error` and `leave_room() -> void`. Publish `room_changed(snapshot: Dictionary)` and `connection_failed(message: String)`.
- [ ] Exchange protocol and build revision before admitting a peer. Use a host-assigned seat ID and an increasing room revision. Accept room snapshots from the host and resolve RPC requests from their actual sender. Check the sender's seat and phase before applying a request. Leave room for a transient transport connection so a full lobby can send a clear rejection before disconnecting.
- [ ] Share the four existing badge styles between `menu_flow.gd` and `character_selection_preview.gd`. Render the lobby seats in numeric order on host and guest devices. Test that P1 remains the host, guests receive unique seats regardless of their ENet peer IDs, and removing P2 leaves P3 in place. Verify a replacement fills P2 when admission reopens.
- [ ] Wire Host and Join and keep Solo on its local path. Enable Android INTERNET permission in the APK preset and verify the built manifest. Check local network permission for the actual target SDK and phone OS versions. [Godot high-level multiplayer](https://docs.godotengine.org/en/4.7/tutorials/networking/high_level_multiplayer.html) · [Android local network permission](https://developer.android.com/privacy-and-security/local-network-permission)
- [ ] Test loopback joins, duplicate attempts, full rooms, version mismatch, timeout, leaving and rehosting, and cleared state after disconnect. Install the same build on two phones and connect over Wi-Fi and a phone hotspot before expanding the UI.

### 2. Synchronize map, Scenario and character selection

**Files** · Extend the session and `scripts/ui/main_flow.gd`, `scripts/ui/map_selection_preview.gd`, `scripts/ui/map_details_data.gd`, `scripts/ui/character_selection_state.gd` and `scripts/ui/character_selection_preview.gd`. Add `tests/lan_selection_flow_test.gd`. Use `scripts/solo_stage_progress.gd` for the host's Scenario unlocks.

- [ ] Add `request_open_map(map_id: StringName) -> void`, `set_scenario(index: int) -> void`, `confirm_map() -> void`, `set_hovered_class(class_id: StringName) -> void` and `set_class_ready(class_id: StringName, ready: bool) -> void`. Publish map, Scenario, unlock display states, phase, peers and deadlines. Apply the same validation to host commands and peer requests.
- [ ] Drive both screens from host phase updates. Preserve guest-local portrait pop-ups and roster scrolling. Bind the guest Scenario display to the shared profile, including Leshen's rounded damage, HP and wave count. Suppress UI command signals while applying received state.
- [ ] Reuse class selection rules where possible. Estimate host clock offset with timed request/response samples and render deadlines from monotonic time. Advance phases only on the host. Ignore stale room revisions and attempt IDs. Add the center fade with existing selection artwork.
- [ ] Drive Character Selection badge labels and skins from the host's seat number. Check both phones with P2 empty and P3 present. P3 must keep its olive badge and `P3` label through class preview and Ready. Verify all four badge matches at a small landscape phone size.
- [ ] Test late join into Details, each Scenario and lock state, guest portrait inspection, guest requests outside permitted phases, simultaneous class locks, timeout fallback, early readiness, and a stale Ready during countdown. Verify the **45-second** timer and centered **5-to-0** countdown on two screens, then the fade into Loading. Preserve solo selection.

### 3. Synchronize resource loading and arena entry

**Files** · Extend the session, `scripts/ui/loading_preview.gd`, `scripts/ui/main_flow.gd`, `scripts/stage1_loading_resources.gd` and `scripts/stage1_entry.gd`. Reuse the `HUDTransition` autoload in `scripts/ui/hud_transition.gd`. Add `tests/lan_loading_readiness_test.gd`.

- [ ] Separate stage preparation, stage reveal and beginning play. Send `report_loaded(attempt_id: int) -> void` after local readiness and `report_load_failed(attempt_id: int, reason: String) -> void` on failure. Use `HUDTransition.run()` to switch screens under black. Send `report_stage_revealed(attempt_id: int) -> void` after the arena fade completes, then schedule the shared start from the host clock. Gate each transition by attempt and phase so duplicates cannot replay the fade.
- [ ] Bind shared roster readiness alongside local loading details. On cancellation, shut down the prepared scene and disconnect its loading signals before returning to the lobby. Preserve the existing solo load-to-play path.
- [ ] Delay one guest during resource loading and again during the stage fade. Verify the others stay on Loading until all scenes are prepared and gameplay stays gated until all stage reveals finish. Check both fades and the navigation cue on phones. Cover a guest leaving at zero, a load failure, duplicate Ready, an old attempt's late Ready, host departure, and repeated attempts. Run `stage1_selection_handoff_test.gd` and `stage1_solo_entry_cadence.gd` as regressions.

### 4. Play a complete two-device match

**Files** · Add `scripts/multiplayer/lan_match.gd` and `tests/lan_match_authority_test.gd`. Integrate `scripts/ancient_forest_map.gd`, `scripts/character_action_qa.gd`, the selected class adapters, `scripts/stage1_entry.gd`, `scripts/stage1_encounter.gd`, `scripts/stage1_cinematic.gd`, the monster and Leshen AI, and `scripts/ui/in_game_overlay.gd`.

- [ ] Use a LAN registry of host-owned actors keyed by peer ID. Send each actor its owner's input and give each device one local camera, touch controller and HUD. Remote replicas render state without reading local controls. Keep the existing solo activation.
- [ ] Simulate movement, skill acceptance, projectiles, AI, damage, health orbs, waves and results on the host. Use reliable delivery for stage transitions, entity lifecycle and discrete action edges. Begin with 20 Hz unreliable ordered movement snapshots and sequenced input updates. Interpolate remote movement, clear stale held input and tune on phones. Give replicated entities stable IDs, and apply gameplay hits and heals exactly once on the host.
- [ ] Send confirmed action state and combat feedback so each phone can render allied and enemy actions, health changes, warnings and hit effects. Drive the local HUD from accepted skill, cooldown and status state. Tie every gameplay update to its attempt and entity ID so Retry never carries over old events.
- [ ] Use living targets for AI and spawn validation. Preserve the 384-scene-unit exclusion around **every** living player, Scenario caps, and pending spawns when anchors are unavailable. Retarget Leshen when his target leaves or is defeated. Publish one entrance, one death cinematic and one result after Leshen and all required adds are defeated.
- [ ] Limit the first playable LAN checkpoint to two seats with Warrior and Priest available. That exercises melee, ranged casts and ally targeting and keeps the LAN roster within the validated adapters. Use the current Scenario waves, boss HP, damage and perception settings. Keep camera, lighting and perception local to each device.
- [ ] Publish the same result to both devices. Save a successful clear to the host's stage progress file only. Host Retry starts a new attempt with the same configuration when the party is intact. Otherwise return to the lobby. Guest departure removes their actor while the encounter continues at the locked Scenario. A local pause menu leaves the shared match running.
- [ ] Exercise drop-through, dashes, hold/release actions, simultaneous hits, ally heals, blocked spawns, all-player defeat, a guest leaving, and both final defeat orders. Play a full Ancient Forest match on two physical phones and check both results.

### 5. Complete co-op support and verify the lab build

**Files** · Extend the match, class and stage adapters, and `scripts/ui/in_game_overlay.gd`. Add `tests/lan_party_rules_test.gd` and record the device matrix in project documentation.

- [ ] Enable all eight supported classes and up to four seats after the two-phone path is stable. Verify hold/release, toggles, targeting, ally healing, persistent effects and dash cancels by class. Show up to three teammate panels with HP and downed or ghost state in the existing HUD positions.
- [ ] Add host-owned downed, revive, ghost and next-wave recovery. Proposed playtest defaults are a **30-second** downed timer, **2-second** hold within **96 scene units**, **25% max HP** on each return and **two** recoveries per player per attempt. Use one budget for teammate revives and automatic next-wave returns. Interrupted revives spend nothing. Choose the nearest eligible downed ally, break ties by seat, and cancel if range or eligibility changes. Keep ghosts in bounds and exclude them from wipe checks. The host keeps hosting when their character is downed or a ghost.
- [ ] Add the planned modifier reveal. The host rolls one distinct modifier per starting player, reveals the result before enemies spawn and keeps the status icons. Proposed first-playtest pool: regular enemies gain **10% HP**, **8% movement speed**, or **10% base attack damage** rounded to an integer, players lose **10% max HP**, or every third regular wave queues **one extra enemy** under the same spawn cap. Exclude the combination of extra enemy damage and reduced player HP. Use the Scenario values as the base and preserve the roll on Retry and guest departure. Roll again for a new match. Test and tune the pool before release. [Game foundation](<C:/Users/Valhaimerd/Desktop/resources/arena-platformer-foundation/GAME-FOUNDATION.md>)
- [ ] Verify a full match on both router Wi-Fi and a phone hotspot. Test wrong IP, Wi-Fi disabled, guest departure during loading and combat, the host app closing or losing its connection, Retry, and a fresh lobby after the result. Exercise three and four seats and small landscape safe areas. Separately replay Solo in airplane mode and verify progress survives force-close. Record both phones playing and showing a result.

## Delivery checkpoints

- **Network flow** · Two phones connect and share lobby seat badges, map, Scenario, class and readiness through arena entry.
- **Required LAN match** · Two phones play the entire Ancient Forest encounter through the same result, with clear connection and disconnect handling.
- **Complete LAN delivery** · Deliver an installable Android APK. Players can host or join, finish a win or loss, retry or return to the lobby, and recover cleanly from disconnects. The same build passes all eight classes, two to four seats, teammate recovery, shared modifiers, and offline solo regression checks.

## Implementation verification

| Check | Evidence |
| --- | --- |
| LAN room and transport | `lan_session_test.gd` passed real ENet loopback with four seats, stable replacement seats, admission errors, all gameplay channels, timeout, cancellation and disconnect handling. |
| Lobby and selection | `lan_selection_flow_test.gd` passed the shared seat badge styles, vacant-seat gap, guest map permissions, Scenario synchronization, class conflicts and both countdowns. The host lobby, guest map details, character selection and countdown were also inspected in Godot at 640 × 360. |
| Full production handoff | `lan_loading_readiness_test.gd` passed in two Godot processes. The guest was deliberately delayed during Loading. Both instances saw the modifier reveal, guest movement, a party loss, Retry with the same modifiers, a shared clear and return to the lobby. The accelerated encounter test ran all Dim waves and checked both Leshen-first and adds-first finish orders. |
| Party combat | Four separate Godot processes joined the production arena, moved, and saw the correct teammate count. P4 left during combat. The three survivors removed that actor and saw the same result. Authority tests exercised an action for each class, ally healing and both recovery paths. A separate two-process run verified the guest Priest's held and released Radiant Burst and confirmed healing on both peers. |
| Solo regression | Main flow, class loading, solo stage cadence, Retry, and quit-stage regressions passed. Some headless runs reported Godot resource diagnostics on shutdown. |
| Android build | `apksigner` verified the signed ARM64 debug APK. The package contains `INTERNET`, the LAN scripts, and the manifests needed to load each class. [Debug APK](C:/Dev/ITSD85-Game/builds/Dark-Bebu-LAN-2026-11-25-debug.apk) |
| Phone verification | Run the same APK on two physical phones for router Wi-Fi and hotspot matches. Record Android versions, host/guest roles, OS backgrounding behavior, touch response, result, and disconnect recovery. |

Guest presentation receives spatial one-shot sounds and confirmed effects. Persistent class action audio loops still play on the host. Headless desktop runs also sometimes reported Godot dummy-renderer texture diagnostics. Validate the full audio and render path on phones.
