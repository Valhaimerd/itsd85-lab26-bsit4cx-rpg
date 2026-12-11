# Ancient Forest slope pursuit and wave audio implementation plan

**Goal** · Restore monster pursuit on walkable Ancient Forest ramps, add the requested audio and wave-clear healing in solo and LAN, and inset the right combat controls.

**Architecture** · Ground traversal uses the shared navigation graph and each monster's collision profile. Stage 1's encounter owns wave transitions, and its per-device cinematic controller already owns the forest and boss players. Carry wave audio events from the authoritative encounter to LAN guests.

**Execution workflow** · Use Superpowers executing-plans and the existing Godot verification scripts. Add failing regressions before changing navigation or audio behavior.

## Findings from the current project

The screenshots show Treants standing above the player on a right-rising slope. The game session was stopped when inspected, so the exact coordinates in the screenshot could not be read. A headless probe with a Rogue target reproduced the same visible stall on two west-side downslopes.

| Ancient Forest case | Grounded start and target in scene units | Result |
| --- | --- | --- |
| Western upper downslope, support `24_8` | Spawn `(3136, 1003)`, target `(2930, 1166)` | Treant and Boar saw the target, returned `no_route`, and moved zero units in 150 physics ticks. Both connected to graph samples at either end, but the graph returned zero connecting steps. |
| Western pit downslope, support `18_11` | Spawn `(2380, 1428)`, target `(2070, 1664)` | Treant and Boar again saw the target and stayed still with `no_route`. Both physically moved downhill when given ordinary horizontal velocity in a separate collision test. |
| Eastern ramp-to-platform seam, `43_8` to `44_9` | Spawn `(5651.3, 1063)`, target `(5764, 1152)` | Stationary Treant saw the target and stalled. The graph had four route steps, but the short walk from the grounded body to the first graph sample was rejected. The existing slope regression applies knockback and therefore covers a different entry into that seam. |
| Western pit uphill | Spawn `(2100, 1634)`, target `(2390, 1450)` | Boar and Treant found 34- and 36-step paths that started away from the player. Wolf found a nine-step route up the near slope. |

Wolf, Mushroom Folk, Golem, Troll, Moss Monster and Goblin advanced on both downslope fixtures. Giant Spider and Wisp started attacks from where they stood. Wisp also had some unavailable graph routes, so its ranged behavior does not establish that its traversal is sound. The ten-monster probe covered four placements. Other ledges and slopes need their own checks.

The visible stall has two confirmed navigation causes. The sampled western graph is disconnected for Boar and Treant on those routes, and the eastern Treant case fails on access to an otherwise connected graph. The navigator's existing retry recognizes movement or a change of support at a join. A stationary actor can remain at the rejected start indefinitely.

## Agreed audio and proposed details

Use the following exact files from `C:/Users/Valhaimerd/Desktop/resources/sounds/Ambience`. Runtime lengths were read by Godot.

| Selected file | Length | Stage playback |
| --- | ---: | --- |
| `Stage 1/Forest Music.mp3` | 168.333 s | Loop at **25%** linear source gain on Music. Use it as the combined forest music and ambience. |
| `Waves/Wave Start.mp3` | 5.642 s | Play once at the actual wave start at **120%** linear source gain on SFX. |
| `Waves/Wave Growl.wav` | 3.000 s | Play once at **120%** linear source gain on SFX, **1.0 s after Wave Start begins**. |
| `Waves/Wave End.mp3` | 1.680 s | Play once at **100%** source gain on SFX when the wave is cleared. |

- **Proposed boss handoff** · Use the existing Leshen entrance timing and fade the forest track out as the existing battle track fades in. Fade back to the forest track after Leshen is defeated for the remainder of the stage. Stop stage music at the result or when leaving.
- **Proposed cue behavior** · Let Start and Growl overlap. The Start clip is still playing at the one-second mark. Use the sequence for the boss wave as well. Cancel a pending Growl on an early clear, defeat, exit, or retry. Play Wave End on a successful clear, including the last wave. Keep the final End cue audible through the result transition.

## Task 1 · Restore grounded pursuit on the failing routes

**Files** · `scripts/terrain_surface_sampler.gd`, `scripts/terrain_graph_builder.gd`, `scripts/monster_navigation_map.gd`, `scripts/monster_navigator.gd`, `tests/stage1_slope_combat_test.gd`, `tests/monster_navigation_map.gd`, and `docs/monster-reusable-navigation.md`.

- [x] Add real-physics regressions for Treant and Boar on supports `24_8` and `18_11`, plus the eastern stationary Treant case. Wait for profile readiness, check floor contact and target visibility, and assert pursuit begins while the player stands still. Include two Treants at separate heights on the western pit ramp. Retain the existing Archer-hit recovery test as a separate case.
- [x] Trace adjacent standing samples and rejected walk sweeps on each western ramp. Repair the missing ground connection at the smallest shared sampler or walk-step boundary supported by that trace. Use the actual body footprint, slope normals and swept collision checks. Verify the nearby uphill route is usable for Boar and Treant when physical traversal proves it safe. Preserve the existing safety for walls, unsupported gaps and one-way platforms.
- [x] For eastern access, choose the verified ramp contact nearest the live foot when a nearby flat lies at another height. The existing access sweep validates that choice. The targeted projection change restored the route so the proposed multi-sample retry was unnecessary.
- [x] Run uphill, downhill, platform and blocked-route fixtures. Cover all ten regular monster profiles and distinguish advancing, ranged attacks from a valid firing position, and truly unreachable targets. Confirm that two nearby monsters can pursue at once, and run a host/guest check so the guest sees the host's pursuit. Keep Leshen's separate locomotion and confirm its existing slope regression.

## Task 2 · Add the forest track and boss handoff

**Files** · `scripts/stage1_cinematic.gd`, `assets/audio/stage1/`, and the stage audio source record. Use `tools/copy-content-asset.ps1` for exact path and SHA-256 validation.

- [x] Register and copy four source files byte-for-byte into `assets/audio/stage1/`. Use a small stage audio manifest with `path`, `workspace_source`, and `sha256` entries if no owning source record exists. Import all files and confirm finite duration.
- [x] Extend the existing stage audio helper to use an MP3 loop for Forest Music and the current WAV loop for the boss. Use per-player gains, with Forest Music at 0.25 and the current boss mix. Route both through the existing Music setting.
- [x] Start Forest Music when the arena becomes playable. Crossfade into the existing boss track on the present cinematic cue, then restore Forest Music after Leshen's defeat. Stop stage-owned loops on results, exit, and retry.
- [x] Verify the intro, both handoffs, and Music bus routing in solo and on host and guest.

## Task 3 · Trigger wave audio from encounter state

**Files** · `scripts/stage1_encounter.gd`, `scripts/stage1_cinematic.gd`, `scripts/multiplayer/lan_match.gd`, and the relevant encounter and LAN tests.

- [x] Play Start immediately in the authoritative `_begin_wave()` transition. Schedule Growl with a cancellable stage-owned one-second delay. Use separate one-shot players so the clips can overlap. Set both linear gains to 1.2 and use the SFX bus.
- [x] Emit a clear cue through the same authoritative wave-clear transition used by Task 4, exactly once when all required enemies are defeated. For the final wave, use the existing boss, add and death-cinematic completion rules. Allow the successful final End cue to finish during the result transition. Cancel pending start sequences on encounter shutdown and use the existing stage lifetime for cleanup.
- [x] Replicate discrete start and clear events reliably, using the attempt and wave number for ordering and deduplication. Host plays its local cue once. Guest runs the same local playback logic from the received event. If the LAN RPC surface changes, use the existing build revision check for version matching.
- [x] Verify opening countdown silence, Start at wave entry, Growl at one second, both 1.2 gains, End on ordinary and final clear, early clear and defeat, result audio, and Retry/Map/Menu cleanup. Confirm the same cue order on both LAN peers.

## Task 4 · Restore health on each wave clear

**Files** · `scripts/stage1_encounter.gd`, `scripts/multiplayer/lan_match.gd`, `tests/stage1_encounter_flow.gd`, and `tests/lan_loading_readiness_test.gd`.

- [x] Use the same authoritative clear transition as Wave End. Once per successful wave, including the final wave, give each living character `0.10 * max_health` and cap the result at max HP. Treat this as an encounter reward. Keep downed and ghost characters on the existing recovery rules.
- [x] Apply the heal on the solo player or the LAN host's living roster before entering the break or showing the clear result. Use the existing snapshots for ordinary HUD updates. Send the final post-heal actor state through the existing reliable actor-action channel before the LAN end message, with the normal epoch checks. Guests receive authoritative HP values.
- [x] Verify the formula with different max HP values, such as a 90-HP Rogue going from 40 to 49 and a 130-HP Paladin going from 60 to 73. Check the max HP cap, one heal per wave, downed and ghost handling, the final clear, and host/guest agreement. A failed or abandoned wave awards no heal.

## Task 5 · Add right-edge clearance to combat controls

**Files** · `scripts/ui/warrior_skill_hud.gd`, `tests/mobile_movement_hud_test.gd`, and `tests/stage1_camera_test.gd`.

- [x] Move the shared Attack, Dash, skill and Revive group another **14 HUD pixels left** at the reference scale. Raise the minimum right safe-area gap from **19 to 33 pixels** and adjust the preferred right gap to add the same 14 pixels on roomy layouts. Keep the existing bottom position and internal button spacing. Use the existing safe-area and overlap calculations so visuals and hit targets move together.
- [x] Update the reference and wide layout checks, then verify the new right gap, the existing bottom clearance, button hit targets, and clearance from movement, Cancel Skill and the charge bar. Cover simulated safe insets and simultaneous touch input.

## Implementation notes

The four-position probe found routes for all ten regular profiles. Most ground pursuers moved closer on the western ramps. Giant Spider and Wisp used their ranged attacks from their starting positions on those fixtures. The eastern ground approach restored pursuit for the stationary Treant and retained Archer hit recovery. Leshen's separate arena traversal passed in both map layouts.

A decoded mix at the requested gains put Wave Start and Growl together just below full scale. The original 40% forest mix peaked 0.33 dB above full scale at the first-wave offset. At the user's requested 25%, the same offline mix peaked at −0.07 dBFS with both sliders at maximum. A listening pass for loop seams, masking and slider feel on speakers or a phone remains open.

The Smoke suite passed on a clean import copy that excluded an old editor-restored QA backup. The Gameplay and LAN suites passed in the live project. The Windows HUD and camera fixtures passed with simulated safe insets and multitouch. The solo encounter passed with either final defeat order, explicit defeat, and quitting to the map.

- [ ] Listen on speakers or a phone for the forest loop seam and clarity of the overlapping cues.

## Verification commands

Run from the live project root after implementation. Require the fixtures' pass markers and inspect Godot errors as well as exit codes.

```powershell
$godot = 'C:/Tools/Godot/Godot_v4.7.2-stable_win64_console.exe'
./tools/verify-project.ps1 -Suite Smoke -Godot $godot
./tools/verify-project.ps1 -Suite Gameplay -Godot $godot -SkipImport
./tools/verify-project.ps1 -Suite Lan -Godot $godot -SkipImport
& $godot --headless --path . --script res://tests/monster_navigation_map.gd
& $godot --headless --path . --script res://tests/stage1_slope_roam_test.gd
& $godot --headless --path . --script res://tests/stage1_encounter_flow.gd
& $godot --headless --path . --script res://tests/mobile_movement_hud_test.gd
& $godot --headless --path . --script res://tests/stage1_camera_test.gd
```

