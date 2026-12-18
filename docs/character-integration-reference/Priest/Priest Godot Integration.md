# Priest Godot integration

Snapshot: 13 November 2026. Workspace paths below are relative to this class directory; they are not `res://` paths. This is integration guidance, not implemented gameplay. Assets marked for review must not be treated as runtime-verified.

[Shared integration guide](<../Godot Sprite Integration Guide.md>) - [Character registry](<priest_staff_animations.json>) - [Identity](<Priest Staff Identity.md>) - [Preset](<Priest Staff Preset.md>) - [Skill overview](<Skills/Priest Skills.md>)

## Character body actions

The character registry records local anchor (32, 58); confirm its anatomical meaning and placement for each action before use.

Casting is grounded and committed: use the body channel enter/hold/release phases and no walking cast. The user-approved jump V4 and forward-moving attack V2 are selected for isolated Godot QA; their export findings remain review-required.

All listed character-registry sheets are horizontal rows of 64 x 64 native cells. Frame indices are zero-based native-sheet cells; fps/loop values are registry animation settings or preview targets, not proof of gameplay timing. "See registry/QA" means no status was captured on this action row, not that it passed review. Registry-listed alternatives are not automatically the active choice.

| Action | Native sheet | Frame indices | Recorded timing / playback | Status |
| --- | --- | --- | --- | --- |
| `idle` | [RENDERED_PRIEST_STAFF_IDLE_V3.png](<Idle/RENDERED_PRIEST_STAFF_IDLE_V3.png>) | 0, 1, 2, 3, 4, 5, 6, 7 | 6 fps, loop | see registry/QA |
| `move` | [RENDERED_PRIEST_STAFF_MOVE_V17.png](<Move/RENDERED_PRIEST_STAFF_MOVE_V17.png>) | 0, 1, 2, 3, 4, 5, 6, 7 | 10 fps, loop | user-selected newest; native and runtime review required |
| `attack` | [RENDERED_PRIEST_STAFF_ATTACK_V3.png](<Attack/RENDERED_PRIEST_STAFF_ATTACK_V3.png>) | 0, 1, 2, 3, 4, 5, 6, 7 | 10 fps, once | see registry/QA |
| `attack_move_forward` | [RENDERED_PRIEST_STAFF_ATTACK_MOVE_FORWARD_V2.png](<Attack Move Forward/RENDERED_PRIEST_STAFF_ATTACK_MOVE_FORWARD_V2.png>) | 0–7 | 8 fps, loop | User-approved source; selected for isolated QA; gait, scale, grip and loop seam require review. |
| `attack_move_backward` | [RENDERED_PRIEST_STAFF_ATTACK_MOVE_BACKWARD_V1.png](<Attack Move Backward/RENDERED_PRIEST_STAFF_ATTACK_MOVE_BACKWARD_V1.png>) | 0, 1, 2, 3, 4, 5, 6, 7 | 8 fps, loop | see registry/QA |
| `cast_enter` | [RENDERED_PRIEST_STAFF_CHANNELING_V1.png](<Channeling/RENDERED_PRIEST_STAFF_CHANNELING_V1.png>) | 0, 1 | 8 fps, once | see registry/QA |
| `cast_hold` | [RENDERED_PRIEST_STAFF_CHANNELING_V1.png](<Channeling/RENDERED_PRIEST_STAFF_CHANNELING_V1.png>) | 2, 3, 4, 5, 6, 7 | 6 fps, loop | see registry/QA |
| `cast_release` | [RENDERED_PRIEST_STAFF_CAST_RELEASE_V1.png](<Cast Release/RENDERED_PRIEST_STAFF_CAST_RELEASE_V1.png>) | 0, 1, 2, 3, 4, 5, 6, 7 | 10 fps, once | see registry/QA |
| `jump` | [RENDERED_PRIEST_STAFF_JUMP_V4.png](<Jump/RENDERED_PRIEST_STAFF_JUMP_V4.png>) | 0–7 | 20 fps, once | Approved source; selected for isolated QA; playback, grounding and jump-to-fall visuals remain review-required. |
| `fall` | [RENDERED_PRIEST_STAFF_FALL_V2.png](<Fall/RENDERED_PRIEST_STAFF_FALL_V2.png>) | 0, 1, 2, 3 | 8 fps, loop | see registry/QA |
| `sneak` | [RENDERED_PRIEST_STAFF_SNEAK_V4.png](<Sneak/RENDERED_PRIEST_STAFF_SNEAK_V4.png>) | 0, 1, 2, 3, 4, 5 | 8 fps, once | see registry/QA |
| `stand_up` | [RENDERED_PRIEST_STAFF_STAND_UP_V7.png](<Stand Up/RENDERED_PRIEST_STAFF_STAND_UP_V7.png>) | 0, 1, 2, 3, 4, 5 | 8 fps, once | see registry/QA |
| `dash` | [RENDERED_PRIEST_STAFF_DASH.png](<Dash/RENDERED_PRIEST_STAFF_DASH.png>) | 0, 1, 2, 3, 4, 5, 6, 7 | 10 fps, once | review required |

Jump V4 and forward-moving attack V2 are selected in isolated QA. Jump V4 played all eight frames before fall in a headless test; visual smoothness, grounding and transitions remain review-required. The forward attack includes uncertain gait and staff length.

## Downed and revival review candidates

The [class action plan](<Downed/Priest Downed Action Plan.md>) and registry record approved source exports. All three are review-required candidates, not active animations. The common sample gives visible-bottom y=58 for the down endpoint, y=50 for the loop and y=59 for the revival entry (exclusive); verify actual grounding, silhouettes, seams and equipment before use.

| Action | Native sheet | Preview |
| --- | --- | --- |
| `down` | [Sheet](<Downed/Down/RENDERED_PRIEST_STAFF_DOWN.png>) | Eight 64 x 64 frames; 100 ms per frame, once. |
| `downed_loop` | [Sheet](<Downed/Downed Loop/RENDERED_PRIEST_STAFF_DOWNED_LOOP.png>) | Eight 64 x 64 frames; 170/160 ms durations, loop. |
| `revived` | [Sheet](<Downed/Revived/RENDERED_PRIEST_STAFF_REVIVED.png>) | Eight 64 x 64 frames; 100 ms per frame, once. |

Workspace paths are not `res://` paths; preview timing is not gameplay timing. Preserve approved assets and do not silently move individual frames.

## Ghost float review candidate

[Ghost float native sheet](<Ghost/RENDERED_PRIEST_STAFF_GHOST_FLOAT.png>) contains eight 64 x 64 frames; the [preview GIF](<Ghost/ANIMATE_PRIEST_STAFF_GHOST_FLOAT.gif>) loops with 170/160 ms durations. The source is approved, but this is a review-required candidate, not an active animation. See the registry for alpha, transform, hashes and actual QA, and the [shared ghost plan](<../Ghost Character Visual Plan.md>) for lifecycle decisions. Appearance and exit artwork are not provided by the float sheet. Workspace paths are not Godot `res://` paths.

## Skill and status visuals

The tables below list existing `RENDERED` PNGs recorded in a registry or, for basic effects without a registry, in the linked design. Dimensions and timing are checked against the native PNG and matching GIF where available; GIF values are **preview settings**, not gameplay cadence. Status is transcribed from the nearest recorded entry or explicitly marked for review. World transforms, precise anchors, playback transitions and Godot runtime remain untested unless a linked record says otherwise. Missing and optional work is called out instead of guessed.

### Basic Staff Attack

Use the two-handed physical poke body variants with detached motion/contact effects. Impact feedback does not deliver an extra hit.

Design: [Priest Attack Effect.md](<Skills/Basic Staff Attack/Priest Attack Effect.md>).

| Component | Native sheet | Frame grid | Decoded GIF preview | Recorded status |
| --- | --- | --- | --- | --- |
| `Impact` | [RENDERED_PRIEST_STAFF_ATTACK_HIT_EFFECT.png](<Skills/Basic Staff Attack/Impact/RENDERED_PRIEST_STAFF_ATTACK_HIT_EFFECT.png>) | 4 x 64x64 | 50 ms/frame, once | see skill design/QA |
| `Motion` | [RENDERED_PRIEST_STAFF_ATTACK_MOTION_EFFECT.png](<Skills/Basic Staff Attack/Motion/RENDERED_PRIEST_STAFF_ATTACK_MOTION_EFFECT.png>) | 4 x 64x64 | 50 ms/frame, once | see skill design/QA |

### Radiant Burst

Form and hold the miniature at the measured casting emitter. A successful enemy target gets the separate one-shot damage burst; an ally or self gets the one-shot healing burst at that recipient. No projectile is implied.

Design: [Radiant Burst Skill.md](<Skills/Radiant Burst/Radiant Burst Skill.md>).

Artwork registry: [priest_staff_radiantburst_animations.json](<Skills/Radiant Burst/priest_staff_radiantburst_animations.json>).

| Component | Native sheet | Frame grid | Decoded GIF preview | Recorded status |
| --- | --- | --- | --- | --- |
| `mini_formation` | [RENDERED_PRIEST_STAFF_RADIANTBURST_MINI_FORMATION.png](<Skills/Radiant Burst/Mini Formation/RENDERED_PRIEST_STAFF_RADIANTBURST_MINI_FORMATION.png>) | 8 x 64x64 | 100 ms/frame, once | source approved exported review required |
| `mini_hold` | [RENDERED_PRIEST_STAFF_RADIANTBURST_MINI_HOLD.png](<Skills/Radiant Burst/Mini Hold/RENDERED_PRIEST_STAFF_RADIANTBURST_MINI_HOLD.png>) | 8 x 64x64 | 100 ms/frame, loop | source approved exported review required |
| `damage_burst` | [RENDERED_PRIEST_STAFF_RADIANTBURST_DAMAGE_BURST.png](<Skills/Radiant Burst/Damage Burst/RENDERED_PRIEST_STAFF_RADIANTBURST_DAMAGE_BURST.png>) | 8 x 64x64 | 100 ms/frame, once | source approved exported review required |
| `healing_burst` | [RENDERED_PRIEST_STAFF_RADIANTBURST_HEALING_BURST.png](<Skills/Radiant Burst/Healing Burst/RENDERED_PRIEST_STAFF_RADIANTBURST_HEALING_BURST.png>) | 8 x 64x64 | 100 ms/frame, once | source approved exported review required |

### Penance

Form and hold the miniature, then repeatedly spawn individual bolt-flight instances while the actual channel is sustained. Each successful delivery can play its impact; eligible absorption recipients receive the glint. Projectile, protection and damage timing are controlled by gameplay, not by repeated visual frames.

Design: [Penance Skill.md](<Skills/Penance/Penance Skill.md>).

Artwork registry: [priest_staff_penance_animations.json](<Skills/Penance/priest_staff_penance_animations.json>).

| Component | Native sheet | Frame grid | Decoded GIF preview | Recorded status |
| --- | --- | --- | --- | --- |
| `mini_formation` | [RENDERED_PRIEST_STAFF_PENANCE_MINI_FORMATION.png](<Skills/Penance/Mini Formation/RENDERED_PRIEST_STAFF_PENANCE_MINI_FORMATION.png>) | 8 x 64x64 | 100 ms/frame, once | source approved exported review required |
| `mini_hold` | [RENDERED_PRIEST_STAFF_PENANCE_MINI_HOLD.png](<Skills/Penance/Mini Hold/RENDERED_PRIEST_STAFF_PENANCE_MINI_HOLD.png>) | 8 x 64x64 | 100 ms/frame, loop | source approved exported review required |
| `bolt_flight` | [RENDERED_PRIEST_STAFF_PENANCE_BOLT_FLIGHT.png](<Skills/Penance/Bolt Flight/RENDERED_PRIEST_STAFF_PENANCE_BOLT_FLIGHT.png>) | 8 x 64x64 | 100 ms/frame, loop | source approved exported review required |
| `impact` | [RENDERED_PRIEST_STAFF_PENANCE_IMPACT.png](<Skills/Penance/Impact/RENDERED_PRIEST_STAFF_PENANCE_IMPACT.png>) | 8 x 64x64 | 100 ms/frame, once | source approved exported review required |
| `absorption_glint` | [RENDERED_PRIEST_STAFF_PENANCE_ABSORPTION_GLINT.png](<Skills/Penance/Absorption Glint/RENDERED_PRIEST_STAFF_PENANCE_ABSORPTION_GLINT.png>) | 8 x 64x64 | 100 ms/frame, loop | source approved exported review required |

### Circle of Healing

Use miniature formation/hold and the caster-centered one-shot healing pulse. Reuse recipient feedback only when confirmed appropriate; the pulse does not independently repeat healing.

Design: [Circle of Healing Skill.md](<Skills/Circle of Healing/Circle of Healing Skill.md>).

Artwork registry: [priest_staff_circleofhealing_animations.json](<Skills/Circle of Healing/priest_staff_circleofhealing_animations.json>).

| Component | Native sheet | Frame grid | Decoded GIF preview | Recorded status |
| --- | --- | --- | --- | --- |
| `mini_formation` | [RENDERED_PRIEST_STAFF_CIRCLEOFHEALING_MINI_FORMATION.png](<Skills/Circle of Healing/Mini Formation/RENDERED_PRIEST_STAFF_CIRCLEOFHEALING_MINI_FORMATION.png>) | 8 x 64x64 | 100 ms/frame, once | source approved exported review required |
| `mini_hold` | [RENDERED_PRIEST_STAFF_CIRCLEOFHEALING_MINI_HOLD.png](<Skills/Circle of Healing/Mini Hold/RENDERED_PRIEST_STAFF_CIRCLEOFHEALING_MINI_HOLD.png>) | 8 x 64x64 | 100 ms/frame, loop | source approved exported review required |
| `healing_pulse` | [RENDERED_PRIEST_STAFF_CIRCLEOFHEALING_HEALING_PULSE.png](<Skills/Circle of Healing/Healing Pulse/RENDERED_PRIEST_STAFF_CIRCLEOFHEALING_HEALING_PULSE.png>) | 8 x 64x64 | 100 ms/frame, once | source approved exported review required |

### Barrier

Form and hold the miniature at the caster emitter. On valid delivery, appearance -> hold loop -> disappearance at the selected fixed world location; do not attach the whole barrier to subsequent caster movement. Actual protection start/end and terrain behavior remain gameplay decisions.

Design: [Barrier Skill.md](<Skills/Barrier/Barrier Skill.md>).

Artwork registry: [priest_staff_barrier_animations.json](<Skills/Barrier/priest_staff_barrier_animations.json>).

| Component | Native sheet | Frame grid | Decoded GIF preview | Recorded status |
| --- | --- | --- | --- | --- |
| `mini_formation` | [RENDERED_PRIEST_STAFF_BARRIER_MINI_FORMATION.png](<Skills/Barrier/Mini Formation/RENDERED_PRIEST_STAFF_BARRIER_MINI_FORMATION.png>) | 8 x 128x128 | 100 ms/frame, once | source approved exported review required |
| `mini_hold` | [RENDERED_PRIEST_STAFF_BARRIER_MINI_HOLD.png](<Skills/Barrier/Mini Hold/RENDERED_PRIEST_STAFF_BARRIER_MINI_HOLD.png>) | 8 x 128x128 | 100 ms/frame, loop | source approved exported review required |
| `appearance` | [RENDERED_PRIEST_STAFF_BARRIER_APPEARANCE.png](<Skills/Barrier/Appearance/RENDERED_PRIEST_STAFF_BARRIER_APPEARANCE.png>) | 8 x 128x128 | 100 ms/frame, once | source approved exported review required |
| `hold` | [RENDERED_PRIEST_STAFF_BARRIER_HOLD.png](<Skills/Barrier/Hold/RENDERED_PRIEST_STAFF_BARRIER_HOLD.png>) | 8 x 128x128 | 100 ms/frame, loop | source approved exported review required |
| `disappearance` | [RENDERED_PRIEST_STAFF_BARRIER_DISAPPEARANCE.png](<Skills/Barrier/Disappearance/RENDERED_PRIEST_STAFF_BARRIER_DISAPPEARANCE.png>) | 8 x 128x128 | 100 ms/frame, once | source approved exported review required |

### Healing Focus

The Priest gains one stack per delivered tier or weapon cast. Stacks improve outgoing healing and shield absorption by 5% each, up to five. The Priest's status strip displays stacks and the shared eight-second timer. Penance's separate shield effect remains attached to its recipient.

No dedicated skill folder/registry was found in this workspace snapshot; use the class skill overview and decide whether a separate visual is needed.

## Sound candidates (15 November 2026)

These existing WAVs are **proposed filename-based mappings** unless the user has explicitly confirmed a use below. Audio has not been auditioned or runtime-tested. The links are workspace paths, not Godot `res://` paths. See the [shared audio handoff](<../Godot Sprite Integration Guide.md#character-sound-handoff-15-november-2026>) for event ownership and review.

| Event or use | Existing sound candidate |
| --- | --- |
| Footsteps | [priest.wav](<../../sounds/Characters/Actions/Footsteps/priest.wav>) |
| Jump | [Jump.wav](<../../sounds/Characters/Actions/Jump.wav>) |
| Landing | [Fall Impact.wav](<../../sounds/Characters/Actions/Fall Impact.wav>) |
| Dash | [Dash.wav](<../../sounds/Characters/Actions/Dash.wav>) |
| Down | [Priest.wav](<../../sounds/Characters/Actions/Down/Priest.wav>) |
| Revival | [Priest.wav](<../../sounds/Characters/Actions/Revive/Priest.wav>) |
| Spell formation, where applicable | [Priest.wav](<../../sounds/Characters/Spells/Formation/Priest.wav>) |
| Spell release, where applicable | [Priest.wav](<../../sounds/Characters/Spells/Release/Priest.wav>) |
| Basic staff strike | [Staff Smack.wav](<../../sounds/Characters/Weapon Basic Melee Attack/Staff Smack.wav>) |
| Basic staff hit | [Staff Hit.wav](<../../sounds/Characters/Weapon Basic Melee Impact/Staff Hit.wav>) |
| Radiant Burst: enemy or ally impact | [Radiant Burst impact sound](<../../sounds/Characters/Spells/Impact/Holy Blast.wav>) |
| Penance | [Penance.wav](<../../sounds/Characters/Spells/Impact/Penance.wav>) |
| Circle of Healing | [Circle of Healing.wav](<../../sounds/Characters/Spells/Impact/Circle of Healing.wav>) |
| Barrier | [Barrier.wav](<../../sounds/Characters/Spells/Impact/Barrier.wav>) |

The user confirmed the Radiant Burst sound plays when the spell impacts an eligible enemy or ally. Exact cue timing, self-target handling and playback remain to be verified. No clearly named Healing Focus passive sound was found.

Current WAV files are preferred; the archived matches under `sounds/old` are not separate selected cues. Exact timing, audio mix, loop behavior, overlap, asset import and runtime playback remain unverified.

## Integration checks and unresolved decisions

- Resolve the actual Godot project, copy/import paths, animation resource setup and engine version before writing `res://` references. These workspace paths are not engine paths.
- Read the linked current skill and character source before implementation. Preview timing is not a substitute for input, movement, damage, healing, status or cooldown decisions.
- Verify attachments, selected facing, native-scale legibility, animation seams, state transitions, pause/interruption, cleanup and multiple concurrent instances. Record any tests actually performed; this document does not establish Godot or live-playback validation.
- Cosmetic particles and sprites never create extra gameplay deliveries. Preserve approved assets, flag missing/review-required art, and use any multiplayer authority rules selected for the actual project.

## Locomotion loop continuity (14 November 2026)

Frame 1 and the final frame must show distinct phases of the same movement cycle. In a zero-indexed eight-frame clip, frame 7 should lead into frame 0 at the same cadence as the other transitions. Use a distinct motion phase in every frame. Small color or detail changes alone do not make a repeated pose distinct. Track each leg through contact, support, lift and swing across the seam. For creatures with more than two legs, track the leg groups. For hovering creatures, continue the hover motion across the seam. Check the source and exported frames, then watch several repetitions at the intended playback speed. Apply this rule to new and revised locomotion loops. Use it when reviewing existing exports and record any failed checks before planning replacements.


The 14 November approved walk replacement is review-required. Its gait, eye detail, color and visible scale against idle need playback and native-scale checks.


The user approved `PRIEST_STAFF_MOVE_V17` on 15 November 2026. Its [export](<Move/PRIEST_STAFF_MOVE_V17 Export.md>) is review-required. The staff and central passing boots need native and playback review. The previously listed move remains in place until the new export passes review; its own review status still applies.
