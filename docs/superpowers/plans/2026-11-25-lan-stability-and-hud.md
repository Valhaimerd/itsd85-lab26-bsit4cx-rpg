# LAN Stability and HUD Implementation Plan

**Status** · Implemented and verified on Windows. Android device playtesting is pending. Updated 26 November 2026.

**Goal** · Make multiplayer skills readable across peers, keep matches running when a guest leaves, simplify the LAN HUD and character selection, and let players discover and join local parties from a list.

**Approach** · Keep the host authoritative for combat and party membership. Each device renders shared cast effects and its own aiming guides. Reuse the existing forest lighting, party names, and responsive HUD.

### Implementation record

- These checks used build `ancient-forest-lan-2`. The [LAN-only multiplayer plan](2026-11-26-lan-only-multiplayer.md) records the current compatible build, Join Party layout, and ZeroTier manual join steps. Discovery uses UDP 7778. The default ENet connection uses UDP 7777.
- Windows loopback checks covered automatic discovery and expiry, admission, measured latency rising and recovering, class selection, guest Radiant Burst lighting on both peers, delayed peer loading, Retry, and the hosted clear unlocking Dark only for the host. An active-stage guest departure removed the target, displayed one named notice, and let the host finish the stage. The departure run completed without gameplay RPC errors after the transport closed.
- The Join Party list was rendered and checked in the Windows game viewport. The [ARM64 Android debug APK](<C:/Dev/ITSD85-Game/builds/Dark Bebu RPG - LAN Stability Debug.apk>) exported successfully and passed Android signature verification. Live Windows–Android discovery and hotspot play require device validation. The two-process checks exited successfully, with Godot resource cleanup diagnostics at shutdown.

## Findings

- The reported crash points to `stage1_encounter.gd:178`, where a regular monster's current target is assigned to a typed `Node`. `lan_match.gd` removes and frees departing actors while the encounter can still retain references to them. Reproduce the exact disconnect sequence before changing cleanup.
- The LAN effect stream mirrors sprites and lines. It carries no skill-light data. Ancient Forest also updates the special fire breath and arcane beam lights through its local-player path. Check guest casts on both views during reproduction because these are separate paths.
- The LAN round setup rolls modifiers, applies gameplay adjustments, and gates match start on player reviews. The selection screen creates a separate P1–P4 status list below the character portraits.

## 1. Make guest departure safe

**Files** · `scripts/multiplayer/lan_match.gd`, `scripts/multiplayer/lan_session.gd`, `scripts/stage1_encounter.gd`, `scripts/game_terrain_monsters.gd`.

- [ ] Extend the LAN fixture to disconnect a guest while a regular monster and Leshen hold that guest as a target. Check mid-wave, a revive in progress, and a departure near the final wave. Capture the engine error as well as the outcome. Exercise both Quit Stage and transport loss, and check host departure separately.
- [ ] Use one idempotent departure path even when both network and roster events fire. Remove the guest from targeting and revive candidates, clear or retarget held references while the actor is valid, then free the actor. The encounter validates stored targets before typed use. If no targetable player is available, clear the target and reacquire when one returns. Preserve the normal defeat result when nobody can continue.
- [ ] Verify survivors keep the same wave and Scenario after a guest departure and can reach a normal result. If the host leaves, return guests to the multiplayer screen with a clear room-closed message. During preparation, preserve the existing safe return to the lobby when the party can no longer start.

## 2. Sync cast lights and keep aiming guides private

**Files** · `scripts/multiplayer/lan_match.gd`, `scripts/ancient_forest_map.gd`, `scripts/stage1_special_lights.gd`, `scripts/terrain_skill_light.gd`, and the skill preview code identified in the reproduction.

- [ ] Reproduce the effect with Priest and Archer, as in the screenshots. Check a guest projectile or impact, a persistent area, and the channeled fire breath and arcane beam. Swap caster roles and compare what the caster and teammate see before and after release.
- [ ] Give shared casts the existing skill lighting on every peer. Recreate lights from the effect's class, action, and lifetime on each device. Use the same colors, light limits, terrain occlusion, and perception rules. Cover point, field, and channeled effects, including light-only anchors. Remove lights when an effect ends, a cast is canceled, or its owning match closes.
- [ ] Render aim lines, target cursors, and placement previews only on the casting player's device, including the LAN guest. Keep actual projectiles, cast areas, impacts, and combat telegraphs shared. Check that cancel, dash, release, and departure clear the relevant guides and effects.
- [ ] Keep target highlights, cooldowns, charges, ammo, cast bars, prompts, personal hit feedback, and UI sounds on the owning player's device. Keep the camera, perception and enemy direction hints local. Send private skill HUD fields only to the owner using the existing owner-directed feedback path. Retain shared actor state, spatial cast and impact audio, teammate HP, downed and revive markers, wave progress, boss HP, and enemy warnings. Keep the revive interaction and progress visible to its participants.
- [ ] On both views, check a guest aim, cancel, and recast. The guest sees the aim guide. Both views see the committed effect subject to their own perception. Departure, cancel, and expired effects leave no orphaned light or guide.

## 3. Add player names and departure notices

**Files** · `scripts/ui/menu_flow.gd`, `scripts/multiplayer/lan_session.gd`, `scripts/multiplayer/lan_match.gd`, and the existing in-game HUD.

- [ ] Add an overhead name centered above each LAN character sprite using one fixed game font. Follow the sprite's position and visibility through terrain or darkness. Keep teammate HP and downed state accessible from the party HUD. Check a full party with 12-character names at phone scale and leave enough room for the revive indicator.
- [ ] Apply one name rule in Options and on the host when accepting LAN names. Proposed rule is `A–Z`, `a–z`, and `0–9`, up to 12 characters, using `Player` for existing or incoming names that become empty after cleanup. Show `Up to 12 letters or digits` in Options. Verify typing, paste, older saved names, and input from a guest.
- [ ] Show `Damiw left the game` using the actual departing player's name at bottom center within the HUD safe area. Keep full opacity for the first 11 seconds, then fade smoothly to zero by 15 seconds. Track each departure once and keep multiple departure messages readable without covering controls. Check the hold, fade, expiry, and cleanup when leaving the match.

## 4. Remove LAN modifiers

**Files** · `scripts/multiplayer/lan_session.gd`, `scripts/multiplayer/lan_match.gd`, `scripts/stage1_entry.gd`, `scripts/stage1_encounter.gd`, `scripts/character_action_qa.gd`, `scripts/ui/warrior_skill_hud.gd`, and the LAN tests.

- [ ] Remove the LAN modifier roll, modifier stat and spawn adjustments, review screen and Continue gate, Modifiers button, and modifier status icons. Start with the chosen Scenario's values. Keep the existing five-second Ready countdown and loading and reveal acknowledgments, including on Retry.
- [ ] Verify a delayed guest still holds the start, then play begins after both peers are ready and the stage reveal finishes. Compare monster HP, damage, speed, wave counts, and party max HP with the configured Scenario and class values.

## 5. Adjust skill spacing and simplify class selection

**Files** · `scripts/ui/warrior_skill_hud.gd`, `scripts/ui/character_selection_preview.gd`, `tests/mobile_movement_hud_test.gd`, and `tests/lan_selection_flow_test.gd`.

- [ ] In the shared touch layout, match the vertical edge gap between the weapon button and the button above it to the horizontal gap between the two upper buttons. In the Priest screenshot these pairs are Radiant Burst and Penance, and Circle of Healing and Barrier. Check actual button edges at narrow and wide landscape sizes with no overlap or touch dead zones.
- [ ] Remove the P1–P4 status rows below the class portraits in character selection. Keep the P1–P4 portrait badges and Ready countdown. Check that class reservations, lobby seats, Ready, and Leave Party still work.

## 6. Discover and join local parties

**Files** · `scripts/ui/menu_flow.gd`, `scripts/multiplayer/lan_session.gd`, `tests/menu_flow_test.gd`, and `tests/lan_session_test.gd`. Use a small discovery helper if needed to keep socket polling out of the menu.

- [ ] Rename the screen to **Join Party** and remove the Wi-Fi or hotspot instruction. Use the space for a scrollable list of party cards. Put the host's validated display name on the left and a Wi-Fi icon and live seat count, such as **3/4**, on the right. Count the host as a seat. Use a globe to represent Internet parties in the future and give each icon an accessible connection-type label.
- [ ] Default the filter button to **All** and cycle through **All → LAN → WAN → All**. Both All and LAN show local parties in this release. Show **Online parties coming later** under WAN. Keep the existing manual join flow behind a compact **Enter IP** control so players can use it if discovery is unavailable.
- [ ] Recommend a LAN-only query and reply on a separate UDP port, using Godot `PacketPeerUDP`. The Join screen sends broadcast queries once a second while browsing All or LAN. The host replies directly during the lobby and map browsing phases, even at capacity. Include the host name, occupied seats, game port, and build identifier. Use the reply's source IP and the existing ENet join and admission flow. Keep one card per endpoint, refresh counts, and expire cards after three seconds without a reply. Stop browsing on Back or Join. [Godot UDP documentation](https://docs.godotengine.org/en/stable/classes/class_packetpeerudp.html#set-broadcast-enabled)
- [ ] Tap a card to join directly. Disable full room cards, show the existing connection status during Join, and resume browsing after a failed attempt. Check discovery without hosts, multiple hosts, seat updates, repeated replies, stale rooms, and a room filling between discovery and tap. Verify the filter cycle and manual entry with touch and keyboard focus.
- [ ] Test Windows-to-Android discovery on a shared router and phone hotspot, then reverse host and guest roles. Check Windows Firewall for the discovery port and verify Android broadcast reception on the device. Use manual IP entry to test direct joining on a network where broadcast discovery fails.

## 7. Show connection latency

**Files** · `scripts/multiplayer/lan_session.gd`, the discovery helper if added, `scripts/ui/menu_flow.gd`, and the existing in-game HUD.

- [ ] Add a connection-quality dot before the connection-type icon on each party card. Measure round-trip latency using the matching discovery query and reply. Show a neutral dot while the measurement is missing or stale. Give the dot a readable latency tooltip and accessibility label.
- [ ] Place a compact label such as **200 ms** at the bottom-left safe edge in multiplayer, as marked in the screenshot. Guests see their current round-trip latency to the host. Recommended host display is the highest current RTT among connected guests, with an accessible label indicating what the number represents. Show a neutral dash until a reading is available. Sample live ENet peer RTT. The session's existing clock sync keeps the lowest observed RTT, which cannot show later spikes. [Godot ENet peer statistics](https://docs.godotengine.org/en/stable/classes/class_enetpacketpeer.html)
- [ ] Use the same thresholds for the card dot and in-game text. **1–99 ms** is green, **100–199 ms** is yellow, and **200 ms and above** is red. Round a valid sub-millisecond reading up to 1 ms. Verify values at 99, 100, 199, and 200 ms, recovery after a spike, missing samples, and the safe area on desktop and phone.

## 8. Clarify host navigation and verify multiplayer loading

**Files** · `scripts/ui/menu_flow.gd`, `scripts/ui/map_selection_preview.gd`, `scripts/ui/character_selection_preview.gd`, `scripts/ui/loading_preview.gd`, `scripts/stage1_entry.gd`, and the LAN selection and loading tests.

- [ ] On the host's map list and map details, keep **Back** as the only exit control. Remove the extra **Leave Party** button. Back goes from map details to the map list, then from the map list to the party lobby. In host character selection, keep **Back** to the party lobby and remove the separate **Leave Party** button.
- [ ] Label the host's party-lobby exit **Disband Party** and keep **Leave Party** for guests. Verify that Back preserves the party, Disband closes it for everyone, and a guest can leave independently.
- [ ] Remove **Cancel Match** and **Leave Party** from multiplayer loading and disable the equivalent Back or Escape shortcut there. Actual disconnects and failed or timed-out loads still follow the room's normal recovery path. Check the control and input behavior during resource loading and while waiting for the party.
- [ ] Continue using actual map and selected party asset loads before arena preparation. Mark each device ready only after it prepares its local arena presentation. Keep **Waiting for party** visible when the local load finishes first. Verify slow devices, failed assets, canceled attempts, and Retry. Late completions from an old attempt must never advance the room or reopen a canceled arena.

## Future WAN milestone

Start with private join codes and a relay while retaining player-hosted combat. A relay provides a reachable endpoint across separate networks. A public WAN browser adds a hosted room directory, regional latency checks, version filtering, and room expiry. Keep that work in a later milestone after the LAN flow is stable. [Relay connection model](https://docs.unity.com/relay/relay-servers)

## Final verification

- [ ] Run the focused Godot LAN session, selection, loading-readiness, and party tests, plus the shared skill/perception and mobile HUD checks. A two-process host/guest run must cover a guest casting, leaving during combat, and the surviving host finishing the stage. Check that a hosted clear still advances only the host's save.
- [ ] Use matching PC and Android builds for the device check. Update the LAN build identifier if the effect or start-sequence messages change. Verify lights and guide privacy from both views on a real phone, and check the notice and touch spacing on its landscape safe area. Record device verification separately from desktop loopback.
