# Fire Mage Godot integration

Snapshot: 13 November 2026. Workspace paths below are relative to this class directory; they are not `res://` paths. This is integration guidance, not implemented gameplay. Assets marked for review must not be treated as runtime-verified.

**Phase 2 QA update, 18 November 2026:** A separate Fire Mage local test scene now exists in the Godot project. See the [QA record](<../../../../../../Dev/ITSD85-Game/itsd-85-game/docs/fire-mage-phase2-qa.md>) and its linked manifest for actual imports, controls, provisional values, tests and limitations. The following tables remain source-asset guidance and do not by themselves establish production readiness.

[Shared integration guide](<../Godot Sprite Integration Guide.md>) - [Character registry](<fire_mage_staff_animations.json>) - [Identity](<Fire Mage Staff Identity.md>) - [Preset](<Fire Mage Staff Preset.md>)

## Character body actions

The character registry records local anchor (32, 58); confirm its anatomical meaning and placement for each action before use.

Use Fire's own COLOR_V2 idle and registered body actions. Cast enter uses source sheet frames 0-1; cast hold uses frames 2-7. Character casting gestures and magical effects are separate. Dash has its own recorded asset and review status.

All listed character-registry sheets are horizontal rows of 64 x 64 native cells. Frame indices are zero-based native-sheet cells; fps/loop values are registry animation settings or preview targets, not proof of gameplay timing. "See registry/QA" means no status was captured on this action row, not that it passed review. Registry-listed alternatives are not automatically the active choice.

| Action | Native sheet | Frame indices | Recorded timing / playback | Status |
| --- | --- | --- | --- | --- |
| `idle` | [RENDERED_FIREMAGE_STAFF_IDLE_COLOR_V2.png](<Idle/RENDERED_FIREMAGE_STAFF_IDLE_COLOR_V2.png>) | 0, 1, 2, 3, 4, 5, 6, 7 | 6 fps, loop | see registry/QA |
| `move` | [RENDERED_FIREMAGE_STAFF_MOVE_V4.png](<Move/RENDERED_FIREMAGE_STAFF_MOVE_V4.png>) | 0, 1, 2, 3, 4, 5, 6, 7 | 10 fps, loop | user-selected newest; native and runtime review required |
| `attack_move_backward` | [RENDERED_FIREMAGE_STAFF_ATTACK_MOVE_BACKWARD_COLOR_V2.png](<Attack Move Backward/RENDERED_FIREMAGE_STAFF_ATTACK_MOVE_BACKWARD_COLOR_V2.png>) | 0, 1, 2, 3, 4, 5, 6, 7 | 10 fps, loop | see registry/QA |
| `attack_move_forward` | [RENDERED_FIREMAGE_STAFF_ATTACK_MOVE_FORWARD_COLOR_V2.png](<Attack Move Forward/RENDERED_FIREMAGE_STAFF_ATTACK_MOVE_FORWARD_COLOR_V2.png>) | 0, 1, 2, 3, 4, 5, 6, 7 | 10 fps, loop | see registry/QA |
| `cast_enter` | [RENDERED_FIREMAGE_STAFF_CHANNELING_COLOR_V2.png](<Channeling/RENDERED_FIREMAGE_STAFF_CHANNELING_COLOR_V2.png>) | 0, 1 | 8 fps, once | see registry/QA |
| `cast_hold` | [RENDERED_FIREMAGE_STAFF_CHANNELING_COLOR_V2.png](<Channeling/RENDERED_FIREMAGE_STAFF_CHANNELING_COLOR_V2.png>) | 2, 3, 4, 5, 6, 7 | 6 fps, loop | see registry/QA |
| `cast_release` | [RENDERED_FIREMAGE_STAFF_CAST_RELEASE_COLOR_V2.png](<Cast Release/RENDERED_FIREMAGE_STAFF_CAST_RELEASE_COLOR_V2.png>) | 0, 1, 2, 3, 4, 5, 6, 7 | 10 fps, once | see registry/QA |
| `jump` | [RENDERED_FIREMAGE_STAFF_JUMP_COLOR_V2.png](<Jump/RENDERED_FIREMAGE_STAFF_JUMP_COLOR_V2.png>) | 0, 1, 2, 3 | 10 fps, once, hold final frame as directed  | see registry/QA |
| `fall` | [RENDERED_FIREMAGE_STAFF_FALL_COLOR_V2.png](<Fall/RENDERED_FIREMAGE_STAFF_FALL_COLOR_V2.png>) | 0, 1, 2, 3 | 8 fps, loop | see registry/QA |
| `sneak` | [RENDERED_FIREMAGE_STAFF_SNEAK_COLOR_V2.png](<Sneak/RENDERED_FIREMAGE_STAFF_SNEAK_COLOR_V2.png>) | 0, 1, 2, 3, 4, 5 | 8 fps, once, hold final frame as directed  | see registry/QA |
| `stand_up` | [RENDERED_FIREMAGE_STAFF_STAND_UP_COLOR_V2.png](<Stand Up/RENDERED_FIREMAGE_STAFF_STAND_UP_COLOR_V2.png>) | 0, 1, 2, 3, 4, 5 | 8 fps, once | see registry/QA |
| `attack` | [RENDERED_FIREMAGE_STAFF_ATTACK_V5_COLOR_V2.png](<Attack/RENDERED_FIREMAGE_STAFF_ATTACK_V5_COLOR_V2.png>) | 0, 1, 2, 3, 4, 5, 6, 7 | 10 fps, once | active |
| `dash` | [RENDERED_FIREMAGE_STAFF_DASH.png](<Dash/RENDERED_FIREMAGE_STAFF_DASH.png>) | 0, 1, 2, 3, 4, 5, 6, 7 | 10 fps, once | review required |

## Downed and revival review candidates

The [class action plan](<Downed/Fire Mage Downed Action Plan.md>) and registry record approved source exports. All three are review-required candidates, not active animations. The common sample gives visible-bottom y=56 for the down endpoint, y=52 for the loop and y=55 for the revival entry (exclusive); verify actual grounding, silhouettes, seams and equipment before use.

| Action | Native sheet | Preview |
| --- | --- | --- |
| `down` | [Sheet](<Downed/Down/RENDERED_FIREMAGE_STAFF_DOWN.png>) | Eight 64 x 64 frames; 100 ms per frame, once. |
| `downed_loop` | [Sheet](<Downed/Downed Loop/RENDERED_FIREMAGE_STAFF_DOWNED_LOOP.png>) | Eight 64 x 64 frames; 170/160 ms durations, loop. |
| `revived` | [Sheet](<Downed/Revived/RENDERED_FIREMAGE_STAFF_REVIVED.png>) | Eight 64 x 64 frames; 100 ms per frame, once. |

Workspace paths are not `res://` paths; preview timing is not gameplay timing. Preserve approved assets and do not silently move individual frames.

## Ghost float review candidate

[Ghost float native sheet](<Ghost/RENDERED_FIREMAGE_STAFF_GHOST_FLOAT.png>) contains eight 64 x 64 frames; the [preview GIF](<Ghost/ANIMATE_FIREMAGE_STAFF_GHOST_FLOAT.gif>) loops with 170/160 ms durations. The source is approved, but this is a review-required candidate, not an active animation. See the registry for alpha, transform, hashes and actual QA, and the [shared ghost plan](<../Ghost Character Visual Plan.md>) for lifecycle decisions. Appearance and exit artwork are not provided by the float sheet. Workspace paths are not Godot `res://` paths.

## Skill and status visuals

The tables below list existing `RENDERED` PNGs recorded in a registry or, for basic effects without a registry, in the linked design. Dimensions and timing are checked against the native PNG and matching GIF where available; GIF values are **preview settings**, not gameplay cadence. Status is transcribed from the nearest recorded entry or explicitly marked for review. World transforms, precise anchors, playback transitions and Godot runtime remain untested unless a linked record says otherwise. Missing and optional work is called out instead of guessed.

### Basic Staff Attack

The physical staff jab uses separate motion and hit effects. Spawn successful contact feedback from the real hit, not each effect frame.

Design: [Fire Mage Attack Effect.md](<Skills/Basic Staff Attack/Fire Mage Attack Effect.md>).

| Component | Native sheet | Frame grid | Decoded GIF preview | Recorded status |
| --- | --- | --- | --- | --- |
| `Impact` | [RENDERED_FIREMAGE_STAFF_ATTACK_HIT_EFFECT.png](<Skills/Basic Staff Attack/Impact/RENDERED_FIREMAGE_STAFF_ATTACK_HIT_EFFECT.png>) | 4 x 64x64 | 50 ms/frame, once | see skill design/QA |
| `Motion` | [RENDERED_FIREMAGE_STAFF_ATTACK_MOTION_EFFECT.png](<Skills/Basic Staff Attack/Motion/RENDERED_FIREMAGE_STAFF_ATTACK_MOTION_EFFECT.png>) | 4 x 64x64 | 50 ms/frame, once | see skill design/QA |

### Fireball

Formation once near the casting emitter, whose position must be measured -> hold loop while held -> one independently moving flight on valid release -> impact once at collision. Releasing before formation completes cancels without a projectile. Registry selects V2 flight, whereas approved smaller V3 is non-active and motion-review-required; resolve the selection rather than switching silently. Gameplay controls collision, aim and area damage. QA uses a 48-unit blast radius, scales the impact visual to its diameter and applies Burning.

Design: [Fireball Skill.md](<Skills/Fireball/Fireball Skill.md>).

Artwork registry: [fire_mage_staff_fireball_animations.json](<Skills/Fireball/fire_mage_staff_fireball_animations.json>).

| Component | Native sheet | Frame grid | Decoded GIF preview | Recorded status |
| --- | --- | --- | --- | --- |
| `flight` | [RENDERED_FIREMAGE_STAFF_FIREBALL_FLIGHT_V2.png](<Skills/Fireball/Flight/RENDERED_FIREMAGE_STAFF_FIREBALL_FLIGHT_V2.png>) | 8 x 64x64 | 80 ms/frame, loop (reconstructed preview) | official source approved exported playback review required |
| `impact` | [RENDERED_FIREMAGE_STAFF_FIREBALL_IMPACT.png](<Skills/Fireball/Impact/RENDERED_FIREMAGE_STAFF_FIREBALL_IMPACT.png>) | 8 x 64x64 | 80 ms/frame, once | source approved exported playback review required |
| `formation` | [RENDERED_FIREMAGE_STAFF_FIREBALL_FORMATION.png](<Skills/Fireball/Formation/RENDERED_FIREMAGE_STAFF_FIREBALL_FORMATION.png>) | 8 x 64x64 | 80 ms/frame, once | source approved exported playback review required |
| `hold` | [RENDERED_FIREMAGE_STAFF_FIREBALL_HOLD.png](<Skills/Fireball/Hold/RENDERED_FIREMAGE_STAFF_FIREBALL_HOLD.png>) | 8 x 64x64 | 80 ms/frame, loop | source approved exported playback review required |

Recorded local Fireball effect pivots: formation (32, 32), hold (32, 33), flight V2 (40, 32), and impact (33, 32). These are effect-local registry estimates, not verified staff-tip or collision offsets; measure actual composition and do not copy them to other spells.

Smaller approved [flight V3 candidate](<Skills/Fireball/Flight/RENDERED_FIREMAGE_STAFF_FIREBALL_FLIGHT_V3.png>) is recorded as non-active and motion-review-required; do not silently substitute it for the registered V2.

### Fire Breath

Use the approved formation once, then hold its miniature loop at the staff tip. On release, emit the four independent 64 x 64 flame variants in the locked direction; do not use a separate fan-start or expiry sheet. Visual flames are independent of the damage timer. The channel lasts four seconds; damage and outward push tick every 0.25 seconds and apply Burning. The direction guide starts at the staff tip, and interruption stops new emission and damage. The QA scene offsets the hold relative to formation for their two-pixel source-edge difference. Source pixels are unchanged.

The [visual revision plan](<Skills/Fire Breath/Fire Breath Visual Revision Plan.md>) and [animation registry](<Skills/Fire Breath/fire_mage_staff_firebreath_animations.json>) contain the source approvals, exact assets and measurements. All six native sheets contain eight 64 x 64 cells; formation and flame variants play once, and the hold loops. Preview timing is 100 ms per frame. Runtime QA has checked both horizontal directions and interruption; phone readability and visual handoff quality remain to be reviewed.

### Meteor

Use the approved miniature preparation and release visuals; spawn independently falling meteor instances for the actual chosen deliveries, with separate impact on contact. Initial QA uses three meteors at the selected ground area, and the released sequence continues independently. World motion and scheduling come from gameplay; cadence, individual target positions and terrain interactions remain unresolved. See the [Fire Mage Phase 2 plan](<../../arena-platformer-foundation/FIRE-MAGE-PHASE2-INTEGRATION-DRAFT.md>).

Design: [Skill Creation.md](<Skills/Meteor/Skill Creation.md>).

The user-approved additional [explosion source](<Skills/Meteor/Explosion/GENERATE_FIREMAGE_STAFF_METEOR_EXPLOSION.png>), [native sheet](<Skills/Meteor/Explosion/RENDERED_FIREMAGE_STAFF_METEOR_EXPLOSION.png>) and [GIF](<Skills/Meteor/Explosion/ANIMATE_FIREMAGE_STAFF_METEOR_EXPLOSION.gif>) are separate from the existing crumbling impact. The 512 × 64 native sheet has eight 64 × 64 cells; the one-shot preview uses 80 ms per frame. The [registry](<Skills/Meteor/fire_mage_staff_meteor_animations.json>) records its approval, hashes and review status. Local QA spawns the explosion at the same contact without an additional hit. Its 48-pixel peak width scales to the individual meteor damage diameter, with ground contact preserved; the animated asymmetric outline is an approximate, not exact, damage boundary. Frame layout and GIF timing were verified; a Godot impact was observed, but complete live transition review remains open.

Artwork registry: [fire_mage_staff_meteor_animations.json](<Skills/Meteor/fire_mage_staff_meteor_animations.json>).

| Component | Native sheet | Frame grid | Decoded GIF preview | Recorded status |
| --- | --- | --- | --- | --- |
| `flight` | [RENDERED_FIREMAGE_STAFF_METEOR_FLIGHT.png](<Skills/Meteor/Flight/RENDERED_FIREMAGE_STAFF_METEOR_FLIGHT.png>) | 8 x 128x128 | 90 ms/frame, loop | source approved exported playback review required |
| `formation` | [RENDERED_FIREMAGE_STAFF_METEOR_FORMATION.png](<Skills/Meteor/Formation/RENDERED_FIREMAGE_STAFF_METEOR_FORMATION.png>) | 8 x 64x64 | 100 ms/frame, once | source approved exported playback review required |
| `hold` | [RENDERED_FIREMAGE_STAFF_METEOR_HOLD.png](<Skills/Meteor/Hold/RENDERED_FIREMAGE_STAFF_METEOR_HOLD.png>) | 8 x 64x64 | 100 ms/frame, loop | source approved exported transition and playback review required |
| `release_shatter` | [RENDERED_FIREMAGE_STAFF_METEOR_RELEASE_SHATTER.png](<Skills/Meteor/Release Shatter/RENDERED_FIREMAGE_STAFF_METEOR_RELEASE_SHATTER.png>) | 8 x 64x64 | 90 ms/frame, once | source approved exported transition and playback review required |
| `impact` | [RENDERED_FIREMAGE_STAFF_METEOR_IMPACT.png](<Skills/Meteor/Impact/RENDERED_FIREMAGE_STAFF_METEOR_IMPACT.png>) | 8 x 128x128 | 80 ms/frame, once | source approved exported transition and playback review required |

### Wall of Flames

Miniature formation/hold/release at the caster leads to independently placed wall formation, held flame and disappearance at the selected world location. Stop successful delivery on canceled preparation; gameplay controls wall duration and damage independently of flame animation. The 48 × 120 scene-unit barrier follows the approved native dimensions; the 80-unit-wide damage area is independently shown in the placement preview. The wall emits separate cosmetic fire particles.

Design: [Wall of Flames Skill.md](<Skills/Wall of Flames/Wall of Flames Skill.md>).

Artwork registry: [fire_mage_staff_wallofflames_animations.json](<Skills/Wall of Flames/fire_mage_staff_wallofflames_animations.json>).

| Component | Native sheet | Frame grid | Decoded GIF preview | Recorded status |
| --- | --- | --- | --- | --- |
| `wall_hold_v2` | [RENDERED_FIREMAGE_STAFF_WALLOFFLAMES_WALL_HOLD_V2.png](<Skills/Wall of Flames/Wall Hold/RENDERED_FIREMAGE_STAFF_WALLOFFLAMES_WALL_HOLD_V2.png>) | 8 x 64x64 | 100 ms/frame, loop | approved and active in local Godot QA; playback review remains |
| `mini_formation` | [RENDERED_FIREMAGE_STAFF_WALLOFFLAMES_MINI_FORMATION.png](<Skills/Wall of Flames/Mini Formation/RENDERED_FIREMAGE_STAFF_WALLOFFLAMES_MINI_FORMATION.png>) | 8 x 64x64 | 100 ms/frame, once | source approved exported playback and transition review required |
| `mini_hold` | [RENDERED_FIREMAGE_STAFF_WALLOFFLAMES_MINI_HOLD.png](<Skills/Wall of Flames/Mini Hold/RENDERED_FIREMAGE_STAFF_WALLOFFLAMES_MINI_HOLD.png>) | 8 x 64x64 | 100 ms/frame, loop | source approved exported playback and transition review required |
| `mini_release` | [RENDERED_FIREMAGE_STAFF_WALLOFFLAMES_MINI_RELEASE.png](<Skills/Wall of Flames/Mini Release/RENDERED_FIREMAGE_STAFF_WALLOFFLAMES_MINI_RELEASE.png>) | 8 x 64x64 | 100 ms/frame, once | source approved exported playback and transition review required |
| `wall_disappear_v2` | [RENDERED_FIREMAGE_STAFF_WALLOFFLAMES_WALL_DISAPPEAR_V2.png](<Skills/Wall of Flames/Wall Disappear/RENDERED_FIREMAGE_STAFF_WALLOFFLAMES_WALL_DISAPPEAR_V2.png>) | 8 x 64x64 | 100 ms/frame, once | approved and active in local Godot QA; playback review remains |
| `wall_formation_v2` | [RENDERED_FIREMAGE_STAFF_WALLOFFLAMES_WALL_FORMATION_V2.png](<Skills/Wall of Flames/Wall Formation/RENDERED_FIREMAGE_STAFF_WALLOFFLAMES_WALL_FORMATION_V2.png>) | 8 x 64x64 | 100 ms/frame, once | approved and active in local Godot QA; playback review remains |

### Burning

The approved [V3 particle](<Skills/Burning/RENDERED_FIREMAGE_STAFF_BURNING_PARTICLE_V3.png>) is emitted as independent rising flames around affected targets. The 8 x 64 x 64 sheet plays once per particle. Reapplying burn refreshes one emitter; expiry stops emission and cleans it up. Runtime opacity fades out the faint residual final-frame pixels without modifying the approved art. The [status design](<Skills/Burning/Burning Status.md>) and [registry](<Skills/Burning/fire_mage_staff_burning_animations.json>) record source provenance and remaining review. QA tested a dummy target; different target sizes and final density need visual review.

### Scorching Flames

The passive applies Fire vulnerability on eligible events. No additional dedicated animation is established by the roster; determine whether existing burning feedback accurately communicates the actual status before reuse.

No dedicated skill folder/registry was found in this workspace snapshot; use the class skill overview and decide whether a separate visual is needed.

## Phase 3 sound mapping

The Fire Mage QA scene maps the 14 current WAVs below. In the Godot project, see `docs/fire-mage-phase3-sound-manifest.json` for the imported paths and `docs/fire-mage-phase3-audio-qa.md` for triggers and controls. The links below point to the source recordings. See the [shared audio handoff](<../Godot Sprite Integration Guide.md#character-sound-handoff-15-november-2026>) for event ownership and review.

| Event or use | Existing sound candidate |
| --- | --- |
| Footsteps | [fire.wav](<../../sounds/Characters/Actions/Footsteps/fire.wav>) |
| Jump | [Jump.wav](<../../sounds/Characters/Actions/Jump.wav>) |
| Landing | [Fall Impact.wav](<../../sounds/Characters/Actions/Fall Impact.wav>) |
| Dash | [Dash.wav](<../../sounds/Characters/Actions/Dash.wav>) |
| Down | [Fire Mage.wav](<../../sounds/Characters/Actions/Down/Fire Mage.wav>) |
| Revival | [Fire Mage.wav](<../../sounds/Characters/Actions/Revive/Fire Mage.wav>) |
| Spell formation, where applicable | [Fire Mage.wav](<../../sounds/Characters/Spells/Formation/Fire Mage.wav>) |
| Spell release, where applicable | [Fire Mage.wav](<../../sounds/Characters/Spells/Release/Fire Mage.wav>) |
| Basic staff strike | [Staff Smack.wav](<../../sounds/Characters/Weapon Basic Melee Attack/Staff Smack.wav>) |
| Basic staff hit | [Staff Hit.wav](<../../sounds/Characters/Weapon Basic Melee Impact/Staff Hit.wav>) |
| Fireball | [Fireball.wav](<../../sounds/Characters/Spells/Impact/Fireball.wav>) |
| Fire Breath | [Firebreath.wav](<../../sounds/Characters/Spells/Impact/Firebreath.wav>) |
| Meteor | [Meteor.wav](<../../sounds/Characters/Spells/Impact/Meteor.wav>) |
| Wall of Flames | [Wall of Flames.wav](<../../sounds/Characters/Spells/Impact/Wall of Flames.wav>) |

Fireball sounds on contact. Each released Meteor sounds on its own landing. Fire Breath starts one sound at fan release and fades it out over 0.3 seconds on interruption or after four seconds. The first Wall of Flames plays formation, release and placement. Each subsequent quick wall plays its placement cue on success. Burning and Scorching Flames have no dedicated source recording.

The scene routes these cues to the SFX bus. Final volume, overlap and device playback still need a listening pass.

## Integration checks and unresolved decisions

- Resolve the actual Godot project, copy/import paths, animation resource setup and engine version before writing `res://` references. These workspace paths are not engine paths.
- Read the linked current skill and character source before implementation. Preview timing is not a substitute for input, movement, damage, healing, status or cooldown decisions.
- Verify attachments, selected facing, native-scale legibility, animation seams, state transitions, pause/interruption, cleanup and multiple concurrent instances. Record any tests actually performed; this document does not establish Godot or live-playback validation.
- Cosmetic particles and sprites never create extra gameplay deliveries. Preserve approved assets, flag missing/review-required art, and use any multiplayer authority rules selected for the actual project.

## Locomotion loop continuity (14 November 2026)

Frame 1 and the final frame must show distinct phases of the same movement cycle. In a zero-indexed eight-frame clip, frame 7 should lead into frame 0 at the same cadence as the other transitions. Use a distinct motion phase in every frame. Small color or detail changes alone do not make a repeated pose distinct. Track each leg through contact, support, lift and swing across the seam. For creatures with more than two legs, track the leg groups. For hovering creatures, continue the hover motion across the seam. Check the source and exported frames, then watch several repetitions at the intended playback speed. Apply this rule to new and revised locomotion loops. Use it when reviewing existing exports and record any failed checks before planning replacements.


The 14 November approved walk replacement is review-required. Its gait, eye detail, color and visible scale against idle need playback and native-scale checks.


The user approved `FIREMAGE_STAFF_MOVE_V4` on 15 November 2026. Its [export](<Move/FIREMAGE_STAFF_MOVE_V4 Export.md>) is review-required. Visible alpha>=128 bounds bottom at y54 in each pose, compared with idle sole y58; the action may appear elevated. The previously listed move remains in place until the new export passes review; its own review status still applies.
