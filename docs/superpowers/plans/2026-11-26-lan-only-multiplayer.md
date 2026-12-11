# LAN-Only Multiplayer Implementation Plan

**Status** · Implemented on 26 November 2026. Verified in Windows Godot runtime and in the signed Android export. Physical Windows–Android and ZeroTier sessions are pending.

**Goal** · Remove built-in Internet hosting and room codes from Windows and Android. Keep direct IPv4 multiplayer for LAN and private ZeroTier playtests.

**Architecture** · Keep the existing host-authoritative party and ENet transport. Detach the room-code service and WebRTC from the game. Preserve the prototype outside the Godot project for possible future development.

**Tech stack** · Godot 4.7.2, GDScript, ENet, Windows and Android ARM64.

**References** · [Previous private online plan](2026-11-26-private-online-multiplayer.md), [LAN stability](2026-11-25-lan-stability-and-hud.md), [party chat](2026-11-26-lan-party-chat.md).

## Player flow

- **Host** opens Party Lobby directly. The host can choose which IPv4 address to copy when multiple interfaces are available, use **Copy IP**, choose a map, and disband the party.
- **Join** opens the **Join Party** browser and starts LAN discovery automatically. Use the supplied [Join Party screenshot](references/join-party-lan.png) as the layout reference. Keep the centered title, a fixed **LAN** label at the top right using the existing button artwork, **Back** at the bottom left, and **Enter IP** at the bottom right. The LAN label is display-only.
- Show **No local parties found** in the list area when the list is empty. As hosts are discovered, show selectable party cards with the host name, seat count, LAN icon, and ping. Selecting an available card joins directly. Keep **Enter IP** available for ZeroTier and other manual joins. Remove the All/LAN/WAN filter and the online and room-code actions.
- The host and guests need matching builds with LAN revision `ancient-forest-lan-3`. On the same Wi-Fi or hotspot, the host selects **Multiplayer**, then **Host**. Guests choose **Join** and select the party card. If it does not appear, the host uses **Copy IP** and the guest pastes it in **Enter IP**. Gameplay uses UDP 7777. LAN discovery uses UDP 7778.
- For ZeroTier, authorize each device on the same private network. The host selects their ZeroTier IPv4 from the lobby address picker or copies it from ZeroTier. Guests enter that address under **Enter IP**. If the host is unreachable, the game shows “Could not reach the host. Check the address and your connection, then try again.” Playit endpoint support remains deferred because its assigned public port requires a separate manual join change.
- Keep solo play and the existing two- to four-player rules, chat, loading and readiness, game HUD, Retry, disconnect handling, and host-only Scenario unlocks. Keep profiles and saved progress intact.

## 1. Simplify the menu

- [x] Update `scripts/ui/menu_flow.gd`. Route **Host** to `_host_room()`. Remove the mode picker and its back route. Route **Join** through discovery and the existing `_join_endpoint(address, port)`. Use the discovered room's port when selected from a card and `SESSION.DEFAULT_PORT` for **Enter IP**. Preserve host IPv4 selection and **Copy IP**.
- [x] Move keyboard focus to the next available card or **Enter IP** when a focused room disappears or becomes full. Check that the IP field, Join, and Back remain reachable on narrow Windows and Android landscape views with the keyboard open.
- [x] Update `tests/menu_flow_test.gd`. Check that **Host** enters Party Lobby directly, **Disband Party** returns to Multiplayer, and the host can reopen. Verify that opening **Join Party** starts LAN discovery, the empty-state text gives way to party cards when hosts appear, and selecting an available card joins. Check that the fixed **LAN** label cannot change modes, **Enter IP** still works, invalid IPv4 returns feedback, and room-code and filter controls are absent. Retain full-room, discovery-cleanup, and leave checks. Use the real Host action in the test.
- [x] Compare the empty Join Party view with the supplied screenshot. Check that discovered cards fill the same list area with **Back** and **Enter IP** anchored below it.

## 2. Detach WAN and preserve a rollback copy

- [x] Save the unchanged room-service files and tests, WAN transport scripts and UIDs, native WebRTC addon and licenses, WAN fixture, and copies of edited source/config files outside the Godot project. Record their original paths. The current project has no Git checkout to use as the rollback copy.
- [x] In `scripts/multiplayer/lan_session.gd`, remove the online peer, room-code methods, signaling callbacks, and WebRTC-only ping and cleanup branches. Keep `host_room(port: int = DEFAULT_PORT)`, `join_room(address: String, port: int = DEFAULT_PORT)`, `local_addresses()`, and `latency_msec()` on the existing ENet path. Use `ancient-forest-lan-3` as the new LAN build identifier and use matching Windows and Android builds. Verify a mixed-build client fails cleanly without occupying a seat or leaving the Join screen stuck.
- [x] Remove the signaling setting from `project.godot` and WAN-only files from the active project after confirming the rollback copy. Remove online branches from `tests/lan_loading_readiness_test.gd` while keeping its two-process ENet test. Keep the Android Internet and Wi-Fi multicast permissions in `export_presets.cfg` for ENet and discovery.
- [x] Check for remaining runtime or export references to room codes, the WebRTC addon, and debug signaling overrides. Confirm a debug build with `DARK_BEBU_ONLINE_URL` set still exposes only local hosting and joining. Rebuild the Android APK from clean generated assets and inspect its contents for stale WAN scripts and WebRTC libraries. Retire the old WAN test APK from playtest distribution. Shut down any leftover signaling or relay process dedicated to this project's prototype after identifying it.

## 3. Verify the release path

- [x] Run the headless import and the existing `menu_flow_test.gd`, `menu_adaptive_test.gd`, `lan_session_test.gd`, `lan_selection_flow_test.gd`, and `lan_party_chat_view_test.gd` under `res://tests/`. From the project root use `& 'C:/Tools/Godot/Godot_v4.7.2-stable_win64_console.exe' --headless --path . --editor --import` for import and `--headless --path . --script res://tests/<file>.gd` for each test. Check process exits and logs for failures.
- [x] Run `lan_loading_readiness_test.gd` in two Godot processes using `-- host` on the host and no user arguments on the guest. Verify synchronized loading, shared effects, chat, ping, Retry, and host-only progression. Confirm a guest can leave during loading or play and that the host can disband. Run a solo smoke check with room services down.
- [ ] With matching builds, host on Windows and join on Android over the same Wi-Fi using a room card and manual IP. Repeat with the phone on mobile data and both devices connected to ZeroTier, using the host's ZeroTier IP. Check the IP picker and Copy IP with both adapters active. A loopback pass and a device pass are recorded separately.
- [x] Update the LAN documentation with the resulting Host and Join flow, the current build requirement, the ZeroTier steps, and any device checks still pending.

## Verification

- Windows tests covered live LAN discovery and expiry, clickable and full cards, valid and invalid manual IPv4 entry, keyboard focus recovery, four-player admission, selection, chat, and match authority. Checked the empty and populated Join Party layouts in the game renderer and the manual IP layout with a simulated keyboard-safe area.
- Two Windows processes completed synchronized loading, shared skill lighting, chat, ping, Retry, and a Dim clear that saved the next Scenario only for the host. A separate guest-departure run finished on both peers. The solo stage smoke test passed with signaling stopped. Some Godot fixtures reported resource cleanup diagnostics at shutdown.
- An actual previous-build host rejected the new client without admitting a player. The Join screen reports the matching-build requirement when the old connection drops before admission. Godot logged RPC checksum diagnostics for that intentionally mismatched pair.
- The signed [Android ARM64 debug APK](<C:/Dev/ITSD85-Game/builds/Dark Bebu RPG - LAN Only Debug.apk>) retains Internet and Wi-Fi multicast permissions. Its contents exclude the WAN transport, WebRTC libraries, and signaling fixtures. No Android device was available for the final build test. The laptop had no active ZeroTier membership.
- The previous WAN implementation and test build are in the [rollback archive](../../../../wan-prototype-rollback-2026-11-26/SHA256SUMS.txt). The local signaling prototype was stopped.
