# Ancient Forest Difficulty and Waves Implementation Plan

> **Implemented on 25 November 2026.** The [swarm and healing plan](2026-11-25-ancient-forest-swarm-and-healing.md) records the current wave lists, species rosters and Leshen HP. This document records the initial Scenario settings.

## Difficulty rules

The existing Scenario slider selects one Ancient Forest configuration for the run. Dim is the default and the only tier available at first. Dark expands the roster with poison and a stun threat. Pitch Black introduces Troll knockback and Moss Monster roots during the regular waves. The final wave in every tier requires defeating Leshen and all scheduled regular monsters.

| Rule | Dim | Dark | Pitch Black |
| --- | ---: | ---: | ---: |
| Unlock requirement | Available from the start | Clear Dim | Clear Dark |
| Waves | 10 | 15 | 20 |
| Leshen max HP | 800 | 1200 | 1600 |
| Phase 2 threshold | 400 HP | 600 HP | 800 HP |
| Boss attack damage increase | 0% | 20% | 40% |
| Claw | 14 | 17 | 20 |
| Thorn Throw | 10 | 12 | 14 |
| Root Eruption | 20 | 24 | 28 |
| Full player forward cone | 140° | 135° | 132° |
| Delay before expansion | 0.10 s | 0.20 s | 0.30 s |
| Expansion duration | 0.30 s | 0.30 s | 0.30 s |
| Proposed world ambient RGB | (0.38, 0.40, 0.50) | (0.30, 0.32, 0.41) | (0.22, 0.24, 0.32) |

Round each scaled Leshen attack once to the nearest integer. Use the same final values for the hit and the preview. Preserve the current boss attack cadence, phase behavior, roots, and movement. The runtime uses a `0.342` cone cosine, approximately 70° on each side, and a 0.1 s wait. The proposal treats the requested angle deltas as changes to the **full** cone, giving half-angles of 70°, 67.5°, and 66°. Apply the added delay before the existing 0.3 s expansion. Nearby awareness, range, terrain occlusion, and enemy AI detection use their existing values. Warrior Whirlwind uses full-width cones in both directions throughout the spin. When the spin ends, the ordinary forward cone follows the current turn timer.

Dark and Pitch Black start at roughly 20% and 40% less ambient color intensity than Dim. Dim keeps the current forest look. Change the forest’s existing `NightAmbient` only. Preserve local light strength and falloff, the darkness overlay, and UI contrast. Tint only the map-preview image in the menu to give a rough preview of each tier. Use existing lighting and art. Check the roots warning, incoming projectiles, player outline, pit edges, and health drops at game scale. If a critical warning fails, raise the ambient floor before considering changes to that warning’s presentation.

## Difficulty unlocks

Keep all three Scenario stops in their existing positions. Draw locked stops with the gold padlock from `assets/ui/map_selection/Locked Marker Source.png`, using the same crop as the locked Stage 2 marker. When a tier unlocks, show its existing moon icon. Give each locked stop descriptive text for hover and accessibility, such as “Dark locked. Clear Dim to unlock.” Clicking a locked stop leaves the selection in place. Drag, keyboard, and controller input stop at the highest unlocked tier. The wave count, roster, and boss sheet follow the selected unlocked tier.

Store the highest Ancient Forest difficulty cleared in the existing solo progress file. An actual stage clear records the tier only after Leshen and all required regular monsters are defeated. A lower-tier replay preserves higher unlocks. Failure, quitting, and the boss dying before the wave is clear grant no progress. Reopening the map and restarting the game use the saved unlocks. Retry keeps the current tier. Fresh map details open at Dim.

The old Ancient Forest clear flag still supplies the completion badge and existing stage progression. Legacy saves carry that badge forward and use the new Dim clear to unlock Dark. The old flag does not identify a difficulty tier. Keep Local Host preview-only.

## Waves and pacing

| Tier | Regular roster | Total regulars | Peak scheduled / alive before boss | Final-wave regulars / alive |
| --- | --- | ---: | ---: | ---: |
| Dim | Wolf, Boar, Giant Spider, Wisp, Treant | 47 | 7 / 4 | 5 / 2 |
| Dark | Dim roster, Mushroom Folk, Golem | 90 | 8 / 5 | 6 / 3 |
| Pitch Black | Dark roster, Troll, Moss Monster | 135 | 9 / 6 | 7 / 3 |

Each row below is the regular-monster spawn order. Counts include pending spawns and exclude Leshen. At a live cap, wait for a defeat before trying the next queued spawn. Retain the 10 s opening, 5 s between waves, and at least 1 s between successful spawns. If navigation takes longer than the opening countdown, show “Preparing encounter…” until it is ready. When final-wave play resumes after Leshen’s entrance, wait 1 s before releasing the first regular. During the defeat cinematic, pause the queue and resume it afterward. Keep the ordinary monster stats, spawn safety rules, and health-orb behavior from the recent balance pass.

### Balance checks for review

- Dim introduces the five enemy types by Wave 5. Dark introduces Mushroom Folk on Wave 6 and Golem on Wave 7. Pitch Black introduces Troll on Wave 11 and Moss Monster on Wave 13. As a starting constraint, each regular wave has at most one of Golem, Troll, or Moss Monster. This avoids stacking Golem’s 22-damage stun, Troll knockback, and Moss roots in the same wave.
- Finales use Wolf, Giant Spider, and, in Dark and Pitch Black, Mushroom Folk. Those three profiles each have 11 reachable anchors. The regulars add 165/190/215 raw HP to Leshen’s 800/1200/1600. The earlier scripted 800-HP finale with eight regulars downed both test players. Replay with active dodging before signing off on solo difficulty.
- Read-only Godot preflight with the current collision map found **four** anchors for Treant, **eleven** each for Mushroom Folk and Golem, and **five** each for Troll and Moss Monster. Treant’s four are on the west side. Troll and Moss also qualify on the nearby raised anchor. Verify actual travel time and blocked-spawn recovery with a player far from those anchors. Keep the existing minimum of two clear, mutually reachable anchors per scheduled profile.
- The larger modes raise both density and endurance. Regular monsters total 1,835 / 3,615 / 5,495 raw HP, before the boss, and the fixed breaks add 45 / 70 / 95 seconds. If live Pitch Black feels like cleanup after combat, cut repeated late-wave light enemies before increasing healing or shortening telegraphs.

### Dim

| Wave | Regulars | Spawn order |
| --- | ---: | --- |
| 1 | 2 | Wolf, Wolf |
| 2 | 3 | Wolf, Boar, Wolf |
| 3 | 4 | Wolf, Giant Spider, Boar, Wolf |
| 4 | 4 | Wolf, Wisp, Wolf, Giant Spider |
| 5 | 5 | Wolf, Treant, Boar, Giant Spider, Wisp |
| 6 | 5 | Boar, Wolf, Wisp, Treant, Wolf |
| 7 | 6 | Wolf, Giant Spider, Boar, Wisp, Treant, Wolf |
| 8 | 6 | Wolf, Boar, Giant Spider, Wisp, Boar, Treant |
| 9 | 7 | Wolf, Treant, Giant Spider, Boar, Wisp, Wolf, Treant |
| 10 + Leshen | 5 | Wolf, Giant Spider, Wolf, Wolf, Giant Spider |

### Dark

| Wave | Regulars | Spawn order |
| --- | ---: | --- |
| 1 | 3 | Wolf, Wolf, Boar |
| 2 | 4 | Wolf, Boar, Wolf, Wolf |
| 3 | 4 | Wolf, Giant Spider, Boar, Wolf |
| 4 | 5 | Wolf, Wisp, Boar, Giant Spider, Wolf |
| 5 | 5 | Wolf, Treant, Giant Spider, Boar, Wisp |
| 6 | 6 | Wolf, Mushroom Folk, Boar, Giant Spider, Wisp, Wolf |
| 7 | 6 | Wolf, Golem, Wisp, Giant Spider, Boar, Wolf |
| 8 | 6 | Wolf, Treant, Mushroom Folk, Boar, Wisp, Giant Spider |
| 9 | 7 | Wolf, Boar, Giant Spider, Golem, Wisp, Wolf, Giant Spider |
| 10 | 7 | Wolf, Mushroom Folk, Wisp, Boar, Treant, Wolf, Giant Spider |
| 11 | 7 | Wolf, Golem, Boar, Giant Spider, Wisp, Treant, Wolf |
| 12 | 8 | Wolf, Giant Spider, Mushroom Folk, Boar, Wisp, Mushroom Folk, Wolf, Treant |
| 13 | 8 | Wolf, Golem, Wisp, Boar, Treant, Giant Spider, Wolf, Wisp |
| 14 | 8 | Wolf, Boar, Giant Spider, Mushroom Folk, Treant, Golem, Wisp, Wolf |
| 15 + Leshen | 6 | Wolf, Giant Spider, Mushroom Folk, Wolf, Giant Spider, Wolf |

### Pitch Black

| Wave | Regulars | Spawn order |
| --- | ---: | --- |
| 1 | 3 | Wolf, Boar, Wolf |
| 2 | 4 | Wolf, Boar, Wolf, Wolf |
| 3 | 4 | Wolf, Giant Spider, Boar, Wolf |
| 4 | 5 | Wolf, Wisp, Boar, Giant Spider, Wolf |
| 5 | 5 | Wolf, Treant, Wisp, Boar, Giant Spider |
| 6 | 6 | Wolf, Mushroom Folk, Boar, Wisp, Giant Spider, Wolf |
| 7 | 6 | Wolf, Golem, Wisp, Giant Spider, Boar, Wolf |
| 8 | 6 | Wolf, Treant, Mushroom Folk, Boar, Giant Spider, Wisp |
| 9 | 7 | Wolf, Boar, Giant Spider, Mushroom Folk, Treant, Wisp, Wolf |
| 10 | 7 | Wolf, Golem, Boar, Giant Spider, Wisp, Treant, Wolf |
| 11 | 7 | Wolf, Troll, Boar, Wisp, Treant, Giant Spider, Wolf |
| 12 | 8 | Wolf, Mushroom Folk, Wisp, Boar, Giant Spider, Troll, Wolf, Treant |
| 13 | 8 | Wolf, Moss Monster, Boar, Wisp, Treant, Giant Spider, Wolf, Mushroom Folk |
| 14 | 8 | Wolf, Giant Spider, Boar, Golem, Treant, Wisp, Wolf, Mushroom Folk |
| 15 | 8 | Wolf, Troll, Giant Spider, Wisp, Boar, Treant, Wolf, Giant Spider |
| 16 | 9 | Wolf, Moss Monster, Giant Spider, Mushroom Folk, Wisp, Treant, Boar, Wolf, Wisp |
| 17 | 9 | Wolf, Golem, Giant Spider, Mushroom Folk, Boar, Wisp, Treant, Wolf, Giant Spider |
| 18 | 9 | Wolf, Troll, Boar, Mushroom Folk, Wisp, Treant, Wolf, Giant Spider, Boar |
| 19 | 9 | Wolf, Giant Spider, Boar, Moss Monster, Wisp, Mushroom Folk, Treant, Wolf, Wisp |
| 20 + Leshen | 7 | Wolf, Giant Spider, Mushroom Folk, Wolf, Giant Spider, Mushroom Folk, Wolf |

## Implementation and acceptance

### 1. Shared scenario data and map details

- [x] Add `scripts/stage1_scenarios.gd` as the source for the three tier names, ordered waves, caps, boss HP and integer damage scale, forward cone, turn delay, and ambient color. Expose `normalize_tier(tier: int) -> int`, `get_rules(tier: int) -> Dictionary` with an independent copy for each run, and `scale_boss_damage(base_damage: int, increase_percent: int) -> int`. Default invalid tier values to Dim.
- [x] Use the scenario rules in `scripts/ui/map_details_data.gd` and `scripts/ui/map_selection_preview.gd`. Update the existing WaveCount label, portrait grid, preview image, and Leshen profile when the selected tier changes. Use first appearance order to derive the portraits from the ordered waves. Keep the slider and its focus in place. Use the logical tier selected by the icon or keyboard during any thumb animation. Reopening the popup shows that tier’s boss values.
- [x] Extend `tests/map_selection_preview_test.gd` for 10/15/20 waves, the exact 5/7/9 portraits, scroll and focus with nine entries, and Leshen’s HP and three attack values for each tier. Use the existing local Host feedback and direct/standalone preview modes as regressions.

### 2. Persist difficulty unlocks and guard selection

- [x] Extend `scripts/solo_stage_progress.gd` to read the highest cleared tier from `solo.ancient_forest_highest_cleared_tier` and compute the highest unlocked tier. Treat missing or invalid tier data as no tier clear. Write the existing completion flag and the maximum of the saved and successfully cleared tiers in one save. In `scripts/stage1_entry.gd`, pass the actual run tier to the save call on a successful encounter. Surface save errors through the existing result notice and derive unlocks from saved progress.
- [x] In `scripts/ui/map_selection_preview.gd`, reuse the existing `_lock()` artwork crop for Dark and Pitch Black when locked. Keep the rail geometry fixed and guard icon presses, slider drags, keyboard and controller movement, and Select. Check the request again against solo progress at stage entry so both embedded and standalone launches enforce the same unlock order. Use Dim for a direct entry request without a valid unlocked tier.
- [x] Extend `tests/map_selection_preview_test.gd` and `tests/stage1_encounter_flow.gd` to cover a fresh profile, the legacy clear badge, each sequential unlock, scene reopen and saved-file reload, retry, and a lower-tier replay. Exercise locked markers on every supported input path, direct launch attempts, and failure or quit without advancement. Confirm the lock disappears only for the newly available tier.

### 3. Carry the selected tier into the run and scale Leshen

- [x] Emit `map_selected(map_id: String, difficulty_tier: int)` from the menu. Pass the tier through `scripts/ui/main_flow.gd` into `scripts/stage1_entry.gd` before adding the entry scene. Hold the tier through loading and character selection. On Retry capture the current tier before removing the old entry. For standalone map selection and standalone Retry, extend `scripts/ui/hud_transition.gd` with an optional instance initializer before passing the node to `SceneTree.change_scene_to_node()`. Direct stage launch uses Dim.
- [x] In `scripts/leshen_controlled.gd`, keep the base values 800 HP and 14/10/20 damage and initialize a staged Leshen with the selected max HP and rounded attack values before his dormant pose. Have `scripts/leshen_boss_ai.gd` read half of the instance’s maximum health. Set Thorn Throw’s damage on the projectile in `scripts/leshen_arena_projectile.gd` when spawned. Use the scaled root value in both root-hit paths. Make `scripts/ui/warrior_encounter_qa.gd` read the instance’s maximum health for the live and tracked boss bars.
- [x] Add tests for a selected tier surviving the fade/loading and Retry, plus standalone selection and standalone Retry. In the Leshen regressions, check all three attack delivery paths, including manual and autonomous roots, scaled HUD HP, each phase threshold, and the prior 2 s claw-to-thorn and 1 s thorn-to-claw locks.

### 4. Drive waves and spawn preflight from selected data

- [x] In `scripts/stage1_encounter.gd`, replace the fixed roster, final-wave branches and progress denominators with the selected rules. Prepare only the profiles present in that roster and Leshen. Reuse `scripts/stage1_monster_routes.gd`, actual body clearance, bidirectional anchor checks, and the existing dynamic obstacle handling. Keep a blocked or capacity-limited spawn pending. If a required species misses the preflight target during development, identify the species and fix or add a valid anchor before shipping its tier.
- [x] Enforce the regular and final live caps in `_attempt_spawn` and keep spawn pacing independent of capacity. Use the existing entrance and death callbacks to hold and release the final queue. A win requires the death presentation and every regular, including pending spawns. Failure and Quit Stage still close the current run.
- [x] Adapt `tests/stage1_navigation_spawns.gd` and `tests/stage1_encounter_flow.gd` for all tier schedules, caps, wave counters, temporary obstruction recovery, both final defeat orders, failure, and active-wave quit. Assert that each scheduled species resolves at least two anchors in its selected tier. Include a wide-body case and prove that releasing a cap never causes a catch-up burst. Force a preflight overrun to check the preparation label and measure the normal cold-start time for Pitch Black.

### 5. Apply and verify perception and darkness

- [x] Set the tier on `scripts/ancient_forest_map.gd` before activation. Derive one final cone cosine from the full angle and share it via `scripts/terrain_perception.gd` with `scripts/terrain_runtime.gd`, the actor and projectile visibility rules, and the visual and GPU light-mask shaders in `scripts/terrain_environment_builder.gd` and `scripts/shared_perception_lighting.gd`. Replace the shaders’ fixed dual-cone cosine with the shared full-width cosine. Update `scripts/class_qa_perception.gd` to supply that value too. Plain QA hosts use the current default configuration.
- [x] Assert the 0.10/0.20/0.30 s wait, existing 0.30 s expansion, another turn restarting the timer, and the angular boundary on both sides. Test Whirlwind’s full-width dual cone during a turn and the ordinary timing after exit in Stage 1 and Class Skill QA. Extend the Stage 1 perception and lighting regressions to cover actors, projectiles, walls, and nearby awareness. Verify that other hosts use the existing defaults.
- [x] In rendered Godot, compare the same flat ground, pit and summit views under all three tiers. Check near-black on a small display, readability of ally/player UI and danger cues, and menu roster scroll. Run evasive melee and ranged input probes at the finale, including a 100-HP loadout on Pitch Black. Record time, deaths, and the final result. Inspect late Pitch Black navigation/lighting cost on desktop and mobile where available. Update the map-details and stage-flow docs with measured results.

## Verification results

Godot 4.7.2 headless checks passed all three full encounter schedules in both final-wave defeat orders. Separate checks passed the saved unlock sequence, invalid and legacy progress, locked rail clicks and drags, selection during the transition fade, embedded and standalone Retry, active-wave Quit, failure, ordinary and finale caps, and recovery after temporary spawn blockage. All scheduled profiles passed the anchor preflight. Troll and Moss share a movement graph, giving Pitch Black nine cached graphs including Leshen. The perception checks covered each cone and turn delay, Whirlwind in Stage 1 and Class Skill QA, nearby awareness, wall occlusion, projectiles, and the lighting mask. Arena tests checked tier damage and both root hit paths, phase thresholds, and the existing claw and thorn cooldown gates. Some headless runs emitted resource diagnostics on shutdown.

Rendered desktop QA at 960 × 540 compared the three forest intensities at flat ground, the pit, and the summit. The menu showed the two fresh-profile locks, the intermediate Dark unlock, and Pitch Black’s scrollable roster. Leshen’s ground cracks crossed the terrain surface and were obscured even at Dim brightness. Ancient Forest now draws the existing root warning above the terrain and keeps its visibility behind the same perception and occlusion rules. The approved ambient values were retained. A second rendered check showed the warning on both Dim and Pitch Black.

A rendered Pitch Black Wave 19 sample on AMD Radeon Graphics measured about 2.37 s for cold route preparation and held six regulars alive with three pending. Over 180 desktop frames at a 60 FPS cap, the frame interval had a 16.72 ms median and a 17.98 ms p95. The timed physics callbacks had a 1.22 ms median and a 2.23 ms p95. These figures describe the sampled window on that desktop.

### Evasive input probes

The scripted player started each final wave near the summit with normal health. It sent actual movement, aim, attack, and dash inputs and prioritized Leshen. Times are game seconds after the entrance returned control.

| Tier and loadout | Result |
| --- | --- |
| Dim Warrior | Reached Phase 2 at 26.33 s and defeated Leshen at 69.95 s. At 90 s, the Warrior had 92 HP and four required regulars remained. |
| Dark Archer | Defeated at 76.25 s. Leshen had 606.1 HP. |
| Pitch Black Archer | Defeated at 74.82 s. Leshen had 1,021.9 HP. |

This is functional verification and a scripted balance sample. Human balance playtesting across the full runs and physical mobile performance remain open.
