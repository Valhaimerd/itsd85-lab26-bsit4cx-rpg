# Character phase 1: visual action QA

17 November 2026. Run `res://tests/fixtures/character_action_fixture.tscn` to exercise one selected character while the other seven remain idle. This scene instances the separate idle-lineup scene; it does not modify `Main.tscn` or the existing Paladin test; its former Leshen comparison sprite was removed in the 21 November reset. It is a QA scene, not an implemented production combat system.

## Controls

| Input | QA behavior |
| --- | --- |
| `1`–`8` | Select Warrior, Rogue, Archer, Paladin, Priest, Fire Mage, Frost Mage or Arcane Mage. Selection returns the previous character to its idle lineup position. |
| `A` / `D` or left / right | Move the selected character. |
| `W` or up | Jump; while Archer holds a fully drawn bow, select the upward aim pose. |
| `S` or down | Crouch while grounded; while Archer holds a fully drawn bow, select the downward aim pose. |
| Double-tap `S` or down | Drop through the orange one-way test platform. A single press crouches, and the solid floor and step remain solid. The QA double-tap window is 350 ms. |
| `J` | Preview a basic attack body animation. Hold to repeat basic attacks. Archer instead holds through the bow draw; releasing early cancels, and releasing from aim hold plays recovery. |
| `Shift` | Preview the shared dash body animation and provisional movement. |
| `K` | Preview Archer's grounded kick body action; hold to repeat it. |
| `X`, `R`, `G` | Test grounded down, successful revival from the downed loop, or the ghost float candidate after downing. These are debug triggers, not health, revive-window or multiplayer mechanics. |
| `Q` / `E`, then `P` | Cycle and preview any available phase 1 clip; `P` exits clip preview. The status line marks review-required records. |

The scene uses provisional QA movement speed 180, jump velocity −515.75, gravity 980, dash speed 500 for 0.25 seconds, and a shared standing/crouched rectangle of 40 × 90 / 40 × 54 scene pixels. Dash travel remains 125 scene pixels. The eight-frame dash animation plays at 3.2× its recorded 10 FPS preview rate so its full cycle fits the movement duration; it exits at the end of travel and held movement resumes on the next physics tick. Crouch and stand-up play at 1.5× their recorded preview speeds. At the current 2× sprite scale and 60 Hz physics step, the jump rises approximately 140.12 scene pixels (70.06 native pixels) from the same body reference point to its apex, against the user's 70-native-pixel target. The constant is calibrated for this QA scale and physics step; retest if either changes. These settings remain test values, not final gameplay balance or final per-class collision shapes.

Releasing crouch partway reverses the current crouch frames; pressing down again resumes them. Pressing down partway through stand-up reverses the current stand-up frames; releasing resumes them. The same displayed clip and progress are retained at each reversal. Standing still requires overhead clearance, and grounded crouched down/revive keeps the smaller collision shape until clearance is available. A fully completed crouch uses its separate stand-up sheet for normal recovery; its endpoint poses may differ between approved sheets. Airborne down, ghost recovery and real authoritative revival remain unresolved.

`res://tests/character_crouch_cancel_smoke.gd` covers dash timing and post-dash movement, short crouch taps and reversals in both directions for all eight characters, including an overhead obstruction. The eight-class action-flow and one-way-platform tests also pass. An earlier live Godot QA check confirmed Warrior's frame remained at frame 2 while its crouch playback changed from +1.5× to −1.5×. Phone controls and subjective feel remain untested.

The QA scene includes untextured test geometry: an orange one-way platform 128 scene pixels (64 native pixels) above the floor and a solid green step 112 scene pixels (56 native pixels) high. Jump upward through the orange platform and land on it; double-tap down to descend. The step blocks the character from the side and can be jumped onto. The eight idle lineup positions remain available. This small test area is not the approved full Ancient Forest layout, its final art, or a production player controller.

## Assets and scope

`res://docs/character-phase1-manifest.json` records 118 visual action mappings across the eight classes. Each mapping includes its actual `res://` path, originating workspace path, SHA-256, frame indices, playback rate/loop, recorded review status and source registry entry. The selected native `RENDERED` sheets were copied byte-for-byte into class-owned `res://assets/characters/` folders; matching existing Paladin assets were reused. `GENERATE` and GIF files were not used as runtime textures. Existing review-required exports remain review-required and are present only in this QA scene.

The test includes idle, move, jump, fall, crouch/stand-up, shared dash, available basic-attack variants, and review-only down, downed loop, revived and ghost-float candidates. Archer's basic bow draw/aim/release and non-castable grounded kick body clips are included for visual testing; no arrow or dagger projectile is spawned. The scene omits all skill actions, including Rogue Swipe and Warrior Whirlwind, all casting animations, skill effects, icons and audio. Those belong to later phases.

Following the user's 17 November version audit, QA walks use Warrior V3, Rogue V3, Archer V3, Paladin V7, Priest V17, Fire V4, Frost V4 and Arcane V5. These approved-source exports remain review-required; the earlier Paladin test was updated from V5 to V7. At the user's request, Priest's approved forward-moving attack is now selectable in this isolated QA scene. Its native body is approximately 48–50 pixels high versus idle's 46 pixels, so it remains review-required and is not promoted to a production action. Missing airborne or moving variants are reported in the QA status instead of inventing a substitute. Grounded basic-attack changes between available variants retain the normalized animation phase and facing; there are no hit, projectile or combat events to duplicate. See `res://docs/character-basic-action-cleanup-20261117.md` for deleted paths and hashes.

Held `J` repeats available basic attack cycles; releasing allows the current cycle to finish. Held `K` repeats Archer's grounded kick. Archer's bow retains its distinct draw/hold/release behavior. A live Godot QA check observed Priest moving forward at 180 scene pixels per second while using `attack_move_forward`; a separate check observed dash movement at 500, 3.2× animation playback, and a return to walking with movement held. These are body-animation checks only: damage, projectile creation, skill effects and audio are not implemented in this scene.

## Verification and limits

### Placeholder terrain — 17 November 2026

`res://tests/character_terrain_qa_smoke.gd` exercises all eight selected characters jumping through and landing on the one-way platform, checks that one down press does not drop, tests the double-down drop to solid ground, and jumps onto the solid step. These are desktop physics checks with the common QA collision shape. Touch gestures, monster traversal, actual stage geometry, multiplayer and production movement remain untested.

### Downed-loop floor contact — 17 November 2026

The user reported that all downed loops floated. Their lowest visible native pixels were above the common standing anchor. The QA controller now reads `qa_grounding` data from each `downed_loop` manifest entry and applies a sprite-local vertical offset whenever that clip or its current frame changes. The approved PNGs, cell layout and playback were not edited. The offsets are in native sprite pixels and are multiplied by the scene's common 2× sprite scale at rendering:

| Character | Native Y offset per downed-loop frame |
| --- | --- |
| Warrior | `4, 4, 4, 4, 4, 4, 4, 4` |
| Rogue, V2 | `-2, -2, -2, -2, -2, -2, -2, -2` |
| Archer, V2 | `-1, -1, -1, -1, -1, -1, -1, -1` |
| Paladin, Fire Mage, Arcane Mage | `7, 7, 7, 7, 7, 7, 7, 7` |
| Priest | `9, 9, 9, 9, 10, 10, 10, 10` |
| Frost Mage | `5, 5, 5, 5, 5, 5, 5, 5` |

These offsets align the lowest pixel with alpha at least 128 in each 64 × 64 native frame to the existing row-58 standing reference. That pixel is a measurable visual-contact proxy, not a confirmed anatomical contact point. Priest needs a one-native-pixel offset change for the last four frames because their lowest visible row changes; subjective motion and seams still need review. Downed offsets reset when changing animation, reviving, entering ghost state, exiting clip preview or switching characters. Collapse/revival source-frame contact and transitions remain separately review-required; no per-frame source artwork was repaired.

### Fire Mage walk placement — 17 November 2026

The selected V4 walk has its visible bottom at native row 54 in all eight frames; the idle reference is row 58. The QA manifest applies a uniform +4 native-pixel sprite-local Y offset only while this walk plays. This changes neither source pixels nor animation speed and does not change physics. `res://tests/fire_walk_grounding_smoke.gd` verifies all eight frame bottoms in both facing directions, normal movement and idle, clip preview and class-switch offset cleanup. The visible bottom remains a contact proxy; actual gait and transition aesthetics need live visual review. This placement is QA-only and must be deliberately carried into any eventual production integration.

### Approved Rogue and Archer replacements; mage collapse/revival — 17 November 2026

The user approved four replacement source sheets: Rogue and Archer `downed_loop` and `revived` V2. Each native sheet contains eight transparent 64 × 64 frames using the existing per-class common nearest-sampling transform. The approved source bytes were copied unchanged. GIFs contain eight frames with the existing preview timing; their 256-color shared palette is lossy. The QA manifest now selects the V2 sheets and records per-action offsets. Superseded files were removed after import and runtime state-transition checks; see the cleanup record. Source approval does not establish palette equivalence, seamless breathing, or aesthetic transition quality.

The user later accepted the Rogue and Archer corrections, checked Fire, Frost and Arcane, confirmed Arcane's downed size, and accepted the Fire and Frost walks. This records the user's visual review; it does not change source assets or independently certify palette accuracy, mobile behavior or production readiness.

Fire, Frost and Arcane's collapse and revival clips now have QA-only per-frame vertical placement. These offsets align the lowest visible native pixel with row 58; that pixel can be clothing or equipment and is only a proxy for actual support. Some frames need different offsets, so jitter and anatomical ground contact require visual review. The PNGs, timing, and physics are unchanged. `res://tests/mage_downed_sequence_grounding_smoke.gd` checks all 24 frames per mage in both facings, the down/loop/revival sequence on flat ground and the one-way platform, and offset cleanup on ghost and class switch. `res://tests/character_phase1_flow_smoke.gd` and `res://tests/character_downed_grounding_smoke.gd` exercise the existing eight-class transitions. These checks do not establish production readiness or prove visual smoothness.

`res://tests/character_downed_grounding_smoke.gd` runs all eight characters through actual downed loops, observes all 64 loop frames against the floor line at 2×, checks horizontal flips and confirms revival and clip-preview resets. It also exercises class switching and ghost-state offset cleanup. Live connected-editor checks showed Frost Mage and Priest in their grounded loops; `res://tests/character_downed_grounded_live.png` records the Frost Mage view. This proves the tested visual-bottom alignment in the flat QA scene, not mobile performance, multiplayer authority, subjective animation smoothness or contact on uneven terrain.

`res://tests/character_phase1_smoke.gd` validates all 118 mapped clips and their frame regions, rates, loop flags and paths; excludes skill/casting actions; checks one-character control; and exercises movement, jump, down/revive and crouch clearance, including revival below an obstruction. `res://tests/character_phase1_flow_smoke.gd` exercises movement, jump, crouch, basic attack, dash, down and revive for each of eight classes, Archer's three aim poses/release, Rogue's backward-attack phase/facing transition, and Priest's forward attack. `res://tests/character_attack_repeat_smoke.gd` checks held attack/kick repetition and release for all eight; `res://tests/caster_moving_attack_smoke.gd` checks forward/backward held attack loops and recovery for Priest and the three mages. These automated checks establish the tested state transitions and mappings, not subjective source-art quality or final gameplay correctness.

`res://tests/character_jump_height_smoke.gd` measures the selected body's reference point from takeoff to apex for each of eight classes, divides the scene displacement by the common 2× sprite scale and verifies 70 native pixels within 0.75 pixel. On the current 60 Hz desktop test, all eight measured approximately 70.06 native pixels. Holding jump through landing did not trigger a second jump. This does not test actual terrain clearance, phone joystick thresholds or final game physics.

Every mapped project PNG was hash-compared with its workspace source. Native/export review, animation seams and detailed hand/weapon or foot contacts remain open, including Paladin's tiny eyes, Rogue color/loop and Archer bowstring. One-native-pixel Paladin idle grounding variation was recorded in `character-idle-lineup.md`. No visual defect has been silently repaired or promoted to production status. Real-phone touch, performance, multiplayer authority, damage, projectile lifecycles, audio and actual skill gameplay remain untested.
