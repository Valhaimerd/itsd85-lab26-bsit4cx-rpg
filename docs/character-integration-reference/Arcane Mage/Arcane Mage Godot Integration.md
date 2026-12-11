# Arcane Mage Godot integration

Snapshot: 13 November 2026. Workspace paths below are relative to this class directory; they are not `res://` paths. This is integration guidance, not implemented gameplay. Assets marked for review must not be treated as runtime-verified.

[Shared integration guide](<../Godot Sprite Integration Guide.md>) - [Character registry](<arcane_mage_staff_animations.json>) - [Identity](<Arcane Mage Staff Identity.md>) - [Preset](<Arcane Mage Staff Preset.md>) - [Skill overview](<Skills/Arcane Mage Skills.md>)

## Character body actions

The character registry records local anchor (32, 58); confirm its anatomical meaning and placement for each action before use.

Use Arcane's own V18 staff idle and registered body actions. Cast enter/hold are separate frame subsets of one channeling sheet. Keep gestures, staff attachment and active spell visuals separate; no Arcane Charge mechanic is assumed.

All listed character-registry sheets are horizontal rows of 64 x 64 native cells. Frame indices are zero-based native-sheet cells; fps/loop values are registry animation settings or preview targets, not proof of gameplay timing. "See registry/QA" means no status was captured on this action row, not that it passed review. Registry-listed alternatives are not automatically the active choice.

| Action | Native sheet | Frame indices | Recorded timing / playback | Status |
| --- | --- | --- | --- | --- |
| `idle` | [RENDERED_ARCANEMAGE_STAFF_IDLE_V18.png](<Idle/RENDERED_ARCANEMAGE_STAFF_IDLE_V18.png>) | 0, 1, 2, 3, 4, 5, 6, 7 | 6 fps, loop | see registry/QA |
| `move` | [RENDERED_ARCANEMAGE_STAFF_MOVE_V5.png](<Move/RENDERED_ARCANEMAGE_STAFF_MOVE_V5.png>) | 0, 1, 2, 3, 4, 5, 6, 7 | 10 fps, loop | user-selected newest; native and runtime review required |
| `attack` | [RENDERED_ARCANEMAGE_STAFF_ATTACK_V1.png](<Attack/RENDERED_ARCANEMAGE_STAFF_ATTACK_V1.png>) | 0, 1, 2, 3, 4, 5, 6, 7 | 10 fps, once | see registry/QA |
| `attack_move_forward` | [RENDERED_ARCANEMAGE_STAFF_ATTACK_MOVE_FORWARD_V1.png](<Attack Move Forward/RENDERED_ARCANEMAGE_STAFF_ATTACK_MOVE_FORWARD_V1.png>) | 0, 1, 2, 3, 4, 5, 6, 7 | 8 fps, loop | see registry/QA |
| `attack_move_backward` | [RENDERED_ARCANEMAGE_STAFF_ATTACK_MOVE_BACKWARD_V1.png](<Attack Move Backward/RENDERED_ARCANEMAGE_STAFF_ATTACK_MOVE_BACKWARD_V1.png>) | 0, 1, 2, 3, 4, 5, 6, 7 | 8 fps, loop | see registry/QA |
| `cast_enter` | [RENDERED_ARCANEMAGE_STAFF_CHANNELING_V1.png](<Channeling/RENDERED_ARCANEMAGE_STAFF_CHANNELING_V1.png>) | 0, 1 | 8 fps, once | see registry/QA |
| `cast_hold` | [RENDERED_ARCANEMAGE_STAFF_CHANNELING_V1.png](<Channeling/RENDERED_ARCANEMAGE_STAFF_CHANNELING_V1.png>) | 2, 3, 4, 5, 6, 7 | 6 fps, loop | see registry/QA |
| `cast_release` | [RENDERED_ARCANEMAGE_STAFF_CAST_RELEASE_V1.png](<Cast Release/RENDERED_ARCANEMAGE_STAFF_CAST_RELEASE_V1.png>) | 0, 1, 2, 3, 4, 5, 6, 7 | 10 fps, once | see registry/QA |
| `fall` | [RENDERED_ARCANEMAGE_STAFF_FALL_V1.png](<Fall/RENDERED_ARCANEMAGE_STAFF_FALL_V1.png>) | 0, 1, 2, 3 | 8 fps, loop | see registry/QA |
| `sneak` | [RENDERED_ARCANEMAGE_STAFF_SNEAK_V5.png](<Sneak/RENDERED_ARCANEMAGE_STAFF_SNEAK_V5.png>) | 0, 1, 2, 3, 4, 5 | 8 fps, once | see registry/QA |
| `jump` | [RENDERED_ARCANEMAGE_STAFF_JUMP_V2_COLOR_V1.png](<Jump/RENDERED_ARCANEMAGE_STAFF_JUMP_V2_COLOR_V1.png>) | 0, 1, 2, 3 | 10 fps, once, hold final frame as directed  | see registry/QA |
| `stand_up` | [RENDERED_ARCANEMAGE_STAFF_STAND_UP_V4.png](<Stand Up/RENDERED_ARCANEMAGE_STAFF_STAND_UP_V4.png>) | 0, 1, 2, 3, 4, 5 | 8 fps, once | see registry/QA |
| `dash` | [RENDERED_ARCANEMAGE_STAFF_DASH.png](<Dash/RENDERED_ARCANEMAGE_STAFF_DASH.png>) | 0, 1, 2, 3, 4, 5, 6, 7 | 10 fps, once | review required |

## Downed and revival review candidates

The [class action plan](<Downed/Arcane Mage Downed Action Plan.md>) and registry record approved source exports. All three are review-required candidates, not active animations. The common sample gives visible-bottom y=57 for the down endpoint, y=52 for the loop and y=55 for the revival entry (exclusive); verify actual grounding, silhouettes, seams and equipment before use.

| Action | Native sheet | Preview |
| --- | --- | --- |
| `down` | [Sheet](<Downed/Down/RENDERED_ARCANEMAGE_STAFF_DOWN.png>) | Eight 64 x 64 frames; 100 ms per frame, once. |
| `downed_loop` | [Sheet](<Downed/Downed Loop/RENDERED_ARCANEMAGE_STAFF_DOWNED_LOOP.png>) | Eight 64 x 64 frames; 170/160 ms durations, loop. |
| `revived` | [Sheet](<Downed/Revived/RENDERED_ARCANEMAGE_STAFF_REVIVED.png>) | Eight 64 x 64 frames; 100 ms per frame, once. |

Workspace paths are not `res://` paths; preview timing is not gameplay timing. Preserve approved assets and do not silently move individual frames.

## Ghost float review candidate

[Ghost float native sheet](<Ghost/RENDERED_ARCANEMAGE_STAFF_GHOST_FLOAT.png>) contains eight 64 x 64 frames; the [preview GIF](<Ghost/ANIMATE_ARCANEMAGE_STAFF_GHOST_FLOAT.gif>) loops with 170/160 ms durations. The source is approved, but this is a review-required candidate, not an active animation. See the registry for alpha, transform, hashes and actual QA, and the [shared ghost plan](<../Ghost Character Visual Plan.md>) for lifecycle decisions. Appearance and exit artwork are not provided by the float sheet. Workspace paths are not Godot `res://` paths.

## Skill and status visuals

The tables below list existing `RENDERED` PNGs recorded in a registry or, for basic effects without a registry, in the linked design. Dimensions and timing are checked against the native PNG and matching GIF where available; GIF values are **preview settings**, not gameplay cadence. Status is transcribed from the nearest recorded entry or explicitly marked for review. World transforms, precise anchors, playback transitions and Godot runtime remain untested unless a linked record says otherwise. Missing and optional work is called out instead of guessed.

### Basic Staff Attack

Use the correct two-handed staff-smack body action with separate motion and confirmed-hit visuals; they do not introduce another hit.

Design: [Arcane Mage Attack Effect.md](<Skills/Basic Staff Attack/Arcane Mage Attack Effect.md>).

| Component | Native sheet | Frame grid | Decoded GIF preview | Recorded status |
| --- | --- | --- | --- | --- |
| `Impact` | [RENDERED_ARCANEMAGE_STAFF_ATTACK_HIT_EFFECT.png](<Skills/Basic Staff Attack/Impact/RENDERED_ARCANEMAGE_STAFF_ATTACK_HIT_EFFECT.png>) | 4 x 64x64 | 50 ms/frame, once | see skill design/QA |
| `Motion` | [RENDERED_ARCANEMAGE_STAFF_ATTACK_MOTION_EFFECT.png](<Skills/Basic Staff Attack/Motion/RENDERED_ARCANEMAGE_STAFF_ATTACK_MOTION_EFFECT.png>) | 4 x 64x64 | 50 ms/frame, once | see skill design/QA |

### Arcane Blast

Carved-runestone miniature formation and hold occur at the measured caster emitter; successful delivery plays the target-pop once on the selected eligible enemy. It is not a traveling projectile.

Design: [Arcane Blast Skill.md](<Skills/Arcane Blast/Arcane Blast Skill.md>).

Artwork registry: [arcane_mage_staff_arcaneblast_animations.json](<Skills/Arcane Blast/arcane_mage_staff_arcaneblast_animations.json>).

| Component | Native sheet | Frame grid | Decoded GIF preview | Recorded status |
| --- | --- | --- | --- | --- |
| `mini_formation` | [RENDERED_ARCANEMAGE_STAFF_ARCANEBLAST_MINI_FORMATION.png](<Skills/Arcane Blast/Mini Formation/RENDERED_ARCANEMAGE_STAFF_ARCANEBLAST_MINI_FORMATION.png>) | 8 x 64x64 | 100 ms/frame, once | source approved exported review required |
| `mini_hold` | [RENDERED_ARCANEMAGE_STAFF_ARCANEBLAST_MINI_HOLD.png](<Skills/Arcane Blast/Mini Hold/RENDERED_ARCANEMAGE_STAFF_ARCANEBLAST_MINI_HOLD.png>) | 8 x 64x64 | 100 ms/frame, loop | source approved exported review required |
| `target_pop` | [RENDERED_ARCANEMAGE_STAFF_ARCANEBLAST_TARGET_POP.png](<Skills/Arcane Blast/Target Pop/RENDERED_ARCANEMAGE_STAFF_ARCANEBLAST_TARGET_POP.png>) | 8 x 64x64 | 100 ms/frame, once | source approved exported review required |

### Arcane Missiles

Runestone miniature formation/hold precedes a hold-to-sustain channel. Spawn separate round purple missile-flight instances without trails; each follows its own gameplay path and plays impact once on actual contact. On release stop new emissions; treatment of already launched missiles remains undecided.

Design: [Arcane Missiles Skill.md](<Skills/Arcane Missiles/Arcane Missiles Skill.md>).

Artwork registry: [arcane_mage_staff_arcanemissiles_animations.json](<Skills/Arcane Missiles/arcane_mage_staff_arcanemissiles_animations.json>).

| Component | Native sheet | Frame grid | Decoded GIF preview | Recorded status |
| --- | --- | --- | --- | --- |
| `mini_formation` | [RENDERED_ARCANEMAGE_STAFF_ARCANEMISSILES_MINI_FORMATION.png](<Skills/Arcane Missiles/Mini Formation/RENDERED_ARCANEMAGE_STAFF_ARCANEMISSILES_MINI_FORMATION.png>) | 8 x 64x64 | 100 ms/frame, once | source approved exported review required |
| `mini_hold` | [RENDERED_ARCANEMAGE_STAFF_ARCANEMISSILES_MINI_HOLD.png](<Skills/Arcane Missiles/Mini Hold/RENDERED_ARCANEMAGE_STAFF_ARCANEMISSILES_MINI_HOLD.png>) | 8 x 64x64 | 100 ms/frame, loop | source approved exported review required |
| `missile_flight` | [RENDERED_ARCANEMAGE_STAFF_ARCANEMISSILES_MISSILE_FLIGHT.png](<Skills/Arcane Missiles/Missile Flight/RENDERED_ARCANEMAGE_STAFF_ARCANEMISSILES_MISSILE_FLIGHT.png>) | 8 x 64x64 | 100 ms/frame, loop | source approved exported review required |
| `missile_impact` | [RENDERED_ARCANEMAGE_STAFF_ARCANEMISSILES_MISSILE_IMPACT.png](<Skills/Arcane Missiles/Missile Impact/RENDERED_ARCANEMAGE_STAFF_ARCANEMISSILES_MISSILE_IMPACT.png>) | 8 x 64x64 | 100 ms/frame, once | source approved exported review required |

### Arcane Beam

Runestone formation/hold precedes a hold-to-sustain beam. Use the separate start and repeated/cropped body components along the actual gameplay path; the recorded tile edges do not yet establish seamless tiling. Release or interruption stops further deliveries; range, endpoint and joining need runtime validation.

Artwork registry: [arcane_mage_staff_arcanebeam_animations.json](<Skills/Arcane Beam/arcane_mage_staff_arcanebeam_animations.json>).

| Component | Native sheet | Frame grid | Decoded GIF preview | Recorded status |
| --- | --- | --- | --- | --- |
| `mini_formation` | [RENDERED_ARCANEMAGE_STAFF_ARCANEBEAM_MINI_FORMATION.png](<Skills/Arcane Beam/Mini Formation/RENDERED_ARCANEMAGE_STAFF_ARCANEBEAM_MINI_FORMATION.png>) | 8 x 64x64 | 100 ms/frame, once | source approved exported review required |
| `mini_hold` | [RENDERED_ARCANEMAGE_STAFF_ARCANEBEAM_MINI_HOLD.png](<Skills/Arcane Beam/Mini Hold/RENDERED_ARCANEMAGE_STAFF_ARCANEBEAM_MINI_HOLD.png>) | 8 x 64x64 | 100 ms/frame, loop | source approved exported review required |
| `beam_body` | [RENDERED_ARCANEMAGE_STAFF_ARCANEBEAM_BEAM_BODY.png](<Skills/Arcane Beam/Beam Body/RENDERED_ARCANEMAGE_STAFF_ARCANEBEAM_BEAM_BODY.png>) | 8 x 64x64 | 100 ms/frame, loop | source approved exported review required |
| `beam_start` | [RENDERED_ARCANEMAGE_STAFF_ARCANEBEAM_BEAM_START.png](<Skills/Arcane Beam/Beam Start/RENDERED_ARCANEMAGE_STAFF_ARCANEBEAM_BEAM_START.png>) | 8 x 64x64 | 100 ms/frame, loop | source approved exported review required |

### Burst Blink

Instant successful release has no miniature. Play separate one-shot world-space departure and arrival bursts at actual validated endpoints; invalid attempts do not reuse an old arrival point.

Design: [Burst Blink Skill.md](<Skills/Burst Blink/Burst Blink Skill.md>).

Artwork registry: [arcane_mage_staff_burstblink_animations.json](<Skills/Burst Blink/arcane_mage_staff_burstblink_animations.json>).

| Component | Native sheet | Frame grid | Decoded GIF preview | Recorded status |
| --- | --- | --- | --- | --- |
| `departure` | [RENDERED_ARCANEMAGE_STAFF_BURSTBLINK_DEPARTURE.png](<Skills/Burst Blink/Departure/RENDERED_ARCANEMAGE_STAFF_BURSTBLINK_DEPARTURE.png>) | 8 x 64x64 | 100 ms/frame, once | source approved exported review required |
| `arrival` | [RENDERED_ARCANEMAGE_STAFF_BURSTBLINK_ARRIVAL.png](<Skills/Burst Blink/Arrival/RENDERED_ARCANEMAGE_STAFF_BURSTBLINK_ARRIVAL.png>) | 8 x 64x64 | 100 ms/frame, once | source approved exported review required |

### Fissile Magic

On an eligible passive proc play one compact secondary-explosion one-shot at the actual proc location. Its final PNG frame contains alpha-1 remnants; target attachment, visibility and runtime remain review-required. No automatic recursive proc or extra hit per particle.

Design: [Fissile Magic Skill.md](<Skills/Fissile Magic/Fissile Magic Skill.md>).

Artwork registry: [arcane_mage_staff_fissilemagic_animations.json](<Skills/Fissile Magic/arcane_mage_staff_fissilemagic_animations.json>).

| Component | Native sheet | Frame grid | Decoded GIF preview | Recorded status |
| --- | --- | --- | --- | --- |
| `secondary_explosion` | [RENDERED_ARCANEMAGE_STAFF_FISSILEMAGIC_SECONDARY_EXPLOSION.png](<Skills/Fissile Magic/Secondary Explosion/RENDERED_ARCANEMAGE_STAFF_FISSILEMAGIC_SECONDARY_EXPLOSION.png>) | 8 x 64x64 | 100 ms/frame, once | source approved exported review required |

## Sound candidates (15 November 2026)

These existing WAVs are **proposed filename-based mappings** unless the user has explicitly confirmed a use below. Audio has not been auditioned or runtime-tested. The links are workspace paths, not Godot `res://` paths. See the [shared audio handoff](<../Godot Sprite Integration Guide.md#character-sound-handoff-15-november-2026>) for event ownership and review.

| Event or use | Existing sound candidate |
| --- | --- |
| Footsteps | [arcane.wav](<../../sounds/Characters/Actions/Footsteps/arcane.wav>) |
| Jump | [Jump.wav](<../../sounds/Characters/Actions/Jump.wav>) |
| Landing | [Fall Impact.wav](<../../sounds/Characters/Actions/Fall Impact.wav>) |
| Dash | [Dash.wav](<../../sounds/Characters/Actions/Dash.wav>) |
| Down | [Arcane Mage.wav](<../../sounds/Characters/Actions/Down/Arcane Mage.wav>) |
| Revival | [Arcane Mage.wav](<../../sounds/Characters/Actions/Revive/Arcane Mage.wav>) |
| Spell formation, where applicable | [Arcane Mage.wav](<../../sounds/Characters/Spells/Formation/Arcane Mage.wav>) |
| Spell release, where applicable | [Arcane Mage.wav](<../../sounds/Characters/Spells/Release/Arcane Mage.wav>) |
| Basic staff strike | [Staff Smack.wav](<../../sounds/Characters/Weapon Basic Melee Attack/Staff Smack.wav>) |
| Basic staff hit | [Staff Hit.wav](<../../sounds/Characters/Weapon Basic Melee Impact/Staff Hit.wav>) |
| Arcane Blast | [Arcane Blast.wav](<../../sounds/Characters/Spells/Impact/Arcane Blast.wav>) |
| Arcane Missiles | [Arcane Missiles.wav](<../../sounds/Characters/Spells/Impact/Arcane Missiles.wav>) |
| Arcane Beam | [Arcane Beam.wav](<../../sounds/Characters/Spells/Impact/Arcane Beam.wav>) |
| Fissile Magic | [Fissile Magic.wav](<../../sounds/Characters/Spells/Impact/Fissile Magic.wav>) |
| Burst Blink | [Burst Blink.wav](<../../sounds/Characters/Spells/Impact/Burst Blink.wav>) |

Arcane Beam and Fissile Magic have the sounds linked above; actual event timing and playback remain unverified. Burst Blink is instant and has no miniature formation; generic formation is not implied for it.

Current WAV files are preferred; the archived matches under `sounds/old` are not separate selected cues. Exact timing, audio mix, loop behavior, overlap, asset import and runtime playback remain unverified.

## Integration checks and unresolved decisions

- Resolve the actual Godot project, copy/import paths, animation resource setup and engine version before writing `res://` references. These workspace paths are not engine paths.
- Read the linked current skill and character source before implementation. Preview timing is not a substitute for input, movement, damage, healing, status or cooldown decisions.
- Verify attachments, selected facing, native-scale legibility, animation seams, state transitions, pause/interruption, cleanup and multiple concurrent instances. Record any tests actually performed; this document does not establish Godot or live-playback validation.
- Cosmetic particles and sprites never create extra gameplay deliveries. Preserve approved assets, flag missing/review-required art, and use any multiplayer authority rules selected for the actual project.

## Locomotion loop continuity (14 November 2026)

Frame 1 and the final frame must show distinct phases of the same movement cycle. In a zero-indexed eight-frame clip, frame 7 should lead into frame 0 at the same cadence as the other transitions. Use a distinct motion phase in every frame. Small color or detail changes alone do not make a repeated pose distinct. Track each leg through contact, support, lift and swing across the seam. For creatures with more than two legs, track the leg groups. For hovering creatures, continue the hover motion across the seam. Check the source and exported frames, then watch several repetitions at the intended playback speed. Apply this rule to new and revised locomotion loops. Use it when reviewing existing exports and record any failed checks before planning replacements.


The 14 November approved walk replacement is review-required. Its gait, eye detail, color and visible scale against idle need playback and native-scale checks.


The user approved `ARCANEMAGE_STAFF_MOVE_V5` on 15 November 2026. Its [export](<Move/ARCANEMAGE_STAFF_MOVE_V5 Export.md>) is review-required. Visible bounds include bottom pixels at y59–60 versus idle sole y58; the ground transition needs inspection. The previously listed move remains in place until the new export passes review; its own review status still applies.
