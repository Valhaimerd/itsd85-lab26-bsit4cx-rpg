# Leshen Control Arena Implementation Plan

> **Historical plan:** After the earlier artwork reset, the user approved new body sheets and authorized restoring this arena. The arena is implemented as a manual QA scene; historical asset names and checkboxes below are not the current status. See `docs/leshen-control-arena.md` for current behavior and remaining checks.

> For implementation, use the executing-plans workflow after the user reviews this plan.

**Goal:** Create a separate two-map test arena where the user can control either Fire Mage or Leshen and test their attacks against the other character.

**Architecture:** Reuse the existing Monster AI Arena terrain and Fire Mage QA fixture. Add a manually controlled Leshen and a scene-local coordinator for input, camera, resets, and display. Keep both characters alive in the scene and use their existing or compatible damage interfaces; do not create autonomous boss AI.

**Tech stack:** Godot 4, GDScript, existing native sprite sheets and WAV files.

**Design sources:** The user confirmed that the area action is the existing root cast, the inactive character is a stationary damageable target, and jump height is 140 native pixels. Read the authoritative `resources/AGENTS.md`, `monster definitions/Monster AI and Combat Integration Playbook.md`, `Monster Godot Integration Guide.md`, `Stage 1 Boss/Leshen/Leshen Godot Integration.md`, linked Leshen visual, attack and effect records, and `character definitions/Fire Mage/Fire Mage Godot Integration.md` before implementation.

## Constraints and proposals

- Preserve the existing Monster AI Arena, its two map layouts, Fire Mage controls, and unrelated scenes. No ordinary monster spawns or test dummies in the new scene.
- `1` selects Fire Mage; `2` selects Leshen; `M` changes maps. Both actors remain visible, with input routed only to the selected actor; the inactive actor remains damageable, obeys gravity and collision, and does not start new actions.
- On switching, cancel incomplete input-held preparations and stop further controlled movement; already launched projectiles, effects, ongoing damage and sound tails continue to their natural end. Avoid double events or a stuck held input. These are proposed test-scene rules, not established production rules.
- Proposed Leshen keys: A/D move, W jump, J claw, K branch throw, L root cast, I airborne scream, G grounded scream, P charge, B entrance, H defeat preview. Route keys only to the selected actor and suppress conflicting Fire Mage debug handlers. Display the current bindings on screen.
- The 140-native-pixel jump target is 280 scene units at the existing 2x display scale. This is measured from the physics body's takeoff position to its apex in open space, not the sprite's antlers or a frame-local pose. Use `sqrt(2 * gravity * 280)` for initial upward speed, then verify with physics tolerance. The existing normal arena plan states 70 native pixels, but no prior Leshen jump implementation was found.
- Leshen's approximately 142-native-pixel idle silhouette is much taller than the 64-native-pixel pit clearance. Measure and choose a provisional body collider without silently shrinking artwork or changing maps; report places the boss cannot enter or escape. Provide a reset, and do not claim universal traversal.
- Existing body sheets use eight 192 x 248 cells; detached effects use 64 x 64 cells. Preserve pixels, source order, and provisional playback. Current sheets, transitions, anchors and sound assignments are review-required. Use actual export records for rates and selected files.
- Test-only values and hitboxes are provisional, clearly labeled, and do not establish boss balance. Propose 100 QA health for each actor and 10 QA damage per claw, branch or root cast. A cast can damage a target at most once; visual repeats do not add hits. Charge and screams do not imply damage or status.
- No artwork generation, silent repainting, color adjustment, or replacement of approved assets. Source resources are outside `res://`; copy the selected native PNGs and WAVs into project assets only during authorized implementation.

## Review focus

- A held input during a control switch must not move or fire the wrong actor.
- Damage, existing Fire Mage burning, released projectiles and hit deduplication must survive a control switch correctly.
- Tall Leshen collision, one-way platforms, pit clearance and the 140-pixel apex must be measured on both maps.
- Canceling, changing maps or resetting during an action must remove owned effects and avoid duplicate sounds or damage.
- Previewed, review-required visuals and candidate audio must not be described as approved runtime behavior.

## Task 1: Independent arena, maps and input ownership

**Files:** Create `scenes/LeshenControlArena.tscn` and `scripts/leshen_control_arena.gd`; reuse `scripts/monster_ai_arena.gd` terrain construction with the smallest extraction or composition needed. Create `tests/leshen_control_arena.gd`.

- [ ] Add a focused headless check for two map layouts, one Fire Mage and one Leshen, no active test fixtures or regular-monster AI, and selection via 1 and 2. Run it and confirm it initially fails.
- [ ] Share existing terrain-building behavior without changing the old scene. Instantiate the existing Fire Mage fixture once, hide/disable its embedded fixtures and original terrain, and create a temporary Leshen actor with an appropriately measured provisional collider.
- [ ] Implement scene-local selection, input gating, camera following and an on-screen key legend. Keep physics and damage processing active for the inactive actor; suppress Fire Mage's debug and input paths when not controlled. Guard its inherited fixture-dependent reset and patrol handlers even if the fixtures are removed.
- [ ] Make map switching and an explicit reset clear actors' transient attacks/effects, restore both positions and health, and preserve selected actor. Ensure 1 and 2 cannot also trigger Fire Mage debug behavior.
- [ ] Run `godot --headless --path . --script res://tests/leshen_control_arena.gd` and the existing `res://tests/monster_arena_map_switch.gd`; both must pass. Record the installed Godot executable if it is not on PATH.

## Task 2: Leshen movement, jump and animation assets

**Files:** Create `scripts/leshen_controlled.gd`; import selected native body sheets under `assets/monsters/leshen/`; extend `tests/leshen_control_arena.gd`.

- [ ] Add checks for grounded locomotion, facing, repeated switching, gravity while inactive, and measured 280-scene-unit open-space apex. Include both map layouts and one-way-platform contact.
- [ ] Use the integration record to resolve and verify the idle, MOVE_V3, CHARGE_V2, JUMP_V2, three attacks, scream rise/loop/descent V3, grounded scream V2, death V2 and three entrance sheets. Preserve idle, source pixels, frame order and recorded provisional timing.
- [ ] Implement player-directed walk, charge and physics jump; hold the final jump pose when needed and return to idle or movement on landing. A jump has no automatic attack and charge has no automatic hit.
- [ ] Run the headless check, then inspect both maps live. Record actual collider dimensions, jump apex and routes blocked by Leshen's size; use reset if needed rather than altering maps or art to hide the limitation.

## Task 3: Combat actions and target compatibility

**Files:** Extend `scripts/leshen_controlled.gd`; add the smallest necessary projectile/effect code under `scripts/`; import the selected effect sheets; extend `tests/leshen_control_arena.gd`.

- [ ] Add checks for Fire Mage basic and skill damage against Leshen, burning and ongoing damage, and Leshen claw, one branch, and warned roots against Fire Mage. Include misses, terrain collision, one hit per action, switching during an action, and reset while effects are active.
- [ ] Make Leshen compatible with Fire Mage's `rogue_test_enemies` group and `alive`, `receive_damage_from(attacker, amount)`, `receive_test_hit(amount)` and `receive_ongoing_test_damage(amount)` expectations; inspect all actual callers before finalizing the shape and interfaces. Route Leshen hits to Fire Mage's existing `take_test_damage` method.
- [ ] Implement claw anticipation, single strike and recovery with its separate hand-attached accent. Implement a single straight branch released at a measured frame; let gameplay own collision and lifetime, with a separately faded impact visual.
- [ ] Implement root cast using ground-valid locations on both sides: warning V2 plays once and holds until eruption V1 starts, then the warning is removed. Test one damage delivery per cast and cleanup; mark coordinates, timing, hitbox and range as provisional.
- [ ] Implement scream rise, held loop and descent with a clear stop trigger; grounded scream and entrance/death are selectable previews. Death uses grounded scream then silent collapse; no invented scream damage. Attach and clean up existing debris without turning effects into hits.
- [ ] Run the headless checks. Inspect facing, projectile release hand, ground alignment, warning visibility, body/effect transitions, looping and both target directions in live playback. Record failures without editing approved pixels.

## Task 4: Audio, documentation and final verification

**Files:** Import selected `sounds/Enemies/Elite/*.wav` under `assets/audio/leshen/`; extend scene-local controller/audio code; update this plan with actual checks and relevant integration notes.

- [ ] Audition the seven non-entrance sound candidates and compare them with their named actions; the three entrance clips map to Awaken, Rise and Settle. Document proposed mappings, cues and unassigned sounds. Do not infer a confirmed-hit cue from a miss or let sound cause damage.
- [ ] Route accepted test mappings to action, release or confirmed-impact events; preserve silence for footsteps, jump, landing and charge. Confirm onset, overlap, tails, interruption and map-reset cleanup. Leave boss music unassigned.
- [ ] Run the new scene checks and relevant existing arena and Fire Mage combat checks. Play both maps interactively with both actors and capture actual unresolved issues in the integration notes, including any audio or art that could not be verified.
- [ ] Report exact checks performed, provisional values, visual defects, sound decisions, and untested behavior. Do not claim production boss AI, multiplayer, balance, universal traversal or reviewed artwork.
