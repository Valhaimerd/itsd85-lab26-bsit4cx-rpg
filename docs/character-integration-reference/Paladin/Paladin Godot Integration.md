# Paladin Godot integration

Snapshot: 13 November 2026. Workspace paths below are relative to this class directory; they are not `res://` paths. This is integration guidance, not implemented gameplay. Assets marked for review must not be treated as runtime-verified.

[Shared integration guide](<../Godot Sprite Integration Guide.md>) - [Character registry](<paladin_mace_shield_animations.json>) - [Identity](<Paladin Mace Shield Identity.md>) - [Preset](<Paladin Mace Shield Preset.md>) - [Skill overview](<Skills/Paladin Skills.md>)

## Character body actions

The character registry records local anchor (32, 58); confirm its anatomical meaning and placement for each action before use.

Shield, mace and facing remain consistent. Ordinary and Guard locomotion are separate; the registry contains multiple movement alternatives, so confirm the selected walk rather than assuming the latest suffix. Source approval does not resolve native review, leg alternation or transition issues.

All listed character-registry sheets are horizontal rows of 64 x 64 native cells. Frame indices are zero-based native-sheet cells; fps/loop values are registry animation settings or preview targets, not proof of gameplay timing. "See registry/QA" means no status was captured on this action row, not that it passed review. Registry-listed alternatives are not automatically the active choice.

| Action | Native sheet | Frame indices | Recorded timing / playback | Status |
| --- | --- | --- | --- | --- |
| `idle` | [RENDERED_PALADIN_MACESHIELD_IDLE.png](<Idle/RENDERED_PALADIN_MACESHIELD_IDLE.png>) | 0, 1, 2, 3, 4, 5, 6, 7 | 6 fps, loop | review required |
| `move` | [RENDERED_PALADIN_MACESHIELD_MOVE_V7.png](<Move/RENDERED_PALADIN_MACESHIELD_MOVE_V7.png>) | 0, 1, 2, 3, 4, 5, 6, 7 | 10 fps, loop | user-selected newest; native and runtime review required |
| `sneak` | [RENDERED_PALADIN_MACESHIELD_SNEAK.png](<Sneak/RENDERED_PALADIN_MACESHIELD_SNEAK.png>) | 0, 1, 2, 3, 4, 5 | 8 fps, once | review required |
| `stand_up` | [RENDERED_PALADIN_MACESHIELD_STAND_UP.png](<Stand Up/RENDERED_PALADIN_MACESHIELD_STAND_UP.png>) | 0, 1, 2, 3, 4, 5 | 8 fps, once | review required |
| `jump` | [RENDERED_PALADIN_MACESHIELD_JUMP.png](<Jump/RENDERED_PALADIN_MACESHIELD_JUMP.png>) | 0, 1, 2, 3 | 10 fps, once | review required |
| `fall` | [RENDERED_PALADIN_MACESHIELD_FALL.png](<Fall/RENDERED_PALADIN_MACESHIELD_FALL.png>) | 0, 1, 2, 3 | 8 fps, loop | review required |
| `attack` | [RENDERED_PALADIN_MACESHIELD_ATTACK.png](<Attack/RENDERED_PALADIN_MACESHIELD_ATTACK.png>) | 0, 1, 2, 3, 4, 5, 6, 7 | 10 fps, once | review required |
| `attack_move_forward` | [RENDERED_PALADIN_MACESHIELD_ATTACK_MOVE_FORWARD.png](<Attack Move Forward/RENDERED_PALADIN_MACESHIELD_ATTACK_MOVE_FORWARD.png>) | 0, 1, 2, 3, 4, 5, 6, 7 | 10 fps, once | review required |
| `attack_move_backward` | [RENDERED_PALADIN_MACESHIELD_ATTACK_MOVE_BACKWARD_V2.png](<Attack Move Backward/RENDERED_PALADIN_MACESHIELD_ATTACK_MOVE_BACKWARD_V2.png>) | 0, 1, 2, 3, 4, 5, 6, 7 | 10 fps, once | review required |
| `attack_airborne` | [RENDERED_PALADIN_MACESHIELD_ATTACK_AIRBORNE.png](<Attack Airborne/RENDERED_PALADIN_MACESHIELD_ATTACK_AIRBORNE.png>) | 0, 1, 2, 3, 4, 5, 6, 7 | 10 fps, once | review required |
| `guard_raise` | [RENDERED_PALADIN_MACESHIELD_GUARD_RAISE.png](<Skills/Guard/Raise/RENDERED_PALADIN_MACESHIELD_GUARD_RAISE.png>) | 0, 1, 2, 3, 4, 5, 6, 7 | 10 fps, once | review required |
| `guard_hold` | [RENDERED_PALADIN_MACESHIELD_GUARD_HOLD.png](<Skills/Guard/Hold/RENDERED_PALADIN_MACESHIELD_GUARD_HOLD.png>) | 0, 1, 2, 3, 4, 5, 6, 7 | 10 fps, loop | review required |
| `guard_move_forward` | [RENDERED_PALADIN_MACESHIELD_GUARD_MOVE_FORWARD.png](<Skills/Guard/Move Forward/RENDERED_PALADIN_MACESHIELD_GUARD_MOVE_FORWARD.png>) | 0, 1, 2, 3, 4, 5, 6, 7 | 10 fps, loop | review required |
| `guard_move_backward` | [RENDERED_PALADIN_MACESHIELD_GUARD_MOVE_BACKWARD.png](<Skills/Guard/Move Backward/RENDERED_PALADIN_MACESHIELD_GUARD_MOVE_BACKWARD.png>) | 0, 1, 2, 3, 4, 5, 6, 7 | 10 fps, loop | review required |
| `guard_lower` | [RENDERED_PALADIN_MACESHIELD_GUARD_LOWER.png](<Skills/Guard/Lower/RENDERED_PALADIN_MACESHIELD_GUARD_LOWER.png>) | 0, 1, 2, 3, 4, 5, 6, 7 | 10 fps, once | review required |
| `purge_heal_raise` | [RENDERED_PALADIN_MACESHIELD_PURGEHEAL_RAISE.png](<Skills/Purge Heal/Raise/RENDERED_PALADIN_MACESHIELD_PURGEHEAL_RAISE.png>) | 0, 1, 2, 3, 4, 5, 6, 7 | 10 fps, once | review required |
| `purge_heal_hold` | [RENDERED_PALADIN_MACESHIELD_PURGEHEAL_HOLD.png](<Skills/Purge Heal/Hold/RENDERED_PALADIN_MACESHIELD_PURGEHEAL_HOLD.png>) | 0, 1, 2, 3, 4, 5, 6, 7 | 10 fps, loop | review required |
| `purge_heal_release_recover` | [RENDERED_PALADIN_MACESHIELD_PURGEHEAL_RELEASE_RECOVER.png](<Skills/Purge Heal/Release Recover/RENDERED_PALADIN_MACESHIELD_PURGEHEAL_RELEASE_RECOVER.png>) | 0, 1, 2, 3, 4, 5, 6, 7 | 10 fps, once | review required |
| `purge_heal_mace_glow` | [RENDERED_PALADIN_MACESHIELD_PURGEHEAL_MACE_GLOW.png](<Skills/Purge Heal/Mace Glow/RENDERED_PALADIN_MACESHIELD_PURGEHEAL_MACE_GLOW.png>) | 0, 1, 2, 3, 4, 5, 6, 7 | 10 fps, loop | review required |
| `purge_heal_enemy_strike` | [RENDERED_PALADIN_MACESHIELD_PURGEHEAL_ENEMY_STRIKE_SILVER.png](<Skills/Purge Heal/Enemy Strike/RENDERED_PALADIN_MACESHIELD_PURGEHEAL_ENEMY_STRIKE_SILVER.png>) | 0, 1, 2, 3, 4, 5, 6, 7 | 10 fps, once | review required |
| `purge_heal_self_heal` | [RENDERED_PALADIN_MACESHIELD_PURGEHEAL_SELF_HEAL.png](<Skills/Purge Heal/Self Heal/RENDERED_PALADIN_MACESHIELD_PURGEHEAL_SELF_HEAL.png>) | 0, 1, 2, 3, 4, 5, 6, 7 | 10 fps, once | review required |
| `dash` | [RENDERED_PALADIN_MACESHIELD_DASH.png](<Dash/RENDERED_PALADIN_MACESHIELD_DASH.png>) | 0, 1, 2, 3, 4, 5, 6, 7 | 10 fps, once | review required |

## Downed and revival review candidates

The [class action plan](<Downed/Paladin Downed Action Plan.md>) and registry record approved source exports. All three are review-required candidates, not active animations. The common sample gives visible-bottom y=57 for the down endpoint, y=52 for the loop and y=59 for the revival entry (exclusive); verify actual grounding, silhouettes, seams and equipment before use.

| Action | Native sheet | Preview |
| --- | --- | --- |
| `down` | [Sheet](<Downed/Down/RENDERED_PALADIN_MACESHIELD_DOWN.png>) | Eight 64 x 64 frames; 100 ms per frame, once. |
| `downed_loop` | [Sheet](<Downed/Downed Loop/RENDERED_PALADIN_MACESHIELD_DOWNED_LOOP.png>) | Eight 64 x 64 frames; 170/160 ms durations, loop. |
| `revived` | [Sheet](<Downed/Revived/RENDERED_PALADIN_MACESHIELD_REVIVED.png>) | Eight 64 x 64 frames; 100 ms per frame, once. |

Workspace paths are not `res://` paths; preview timing is not gameplay timing. Preserve approved assets and do not silently move individual frames.

## Ghost float review candidate

[Ghost float native sheet](<Ghost/RENDERED_PALADIN_MACESHIELD_GHOST_FLOAT.png>) contains eight 64 x 64 frames; the [preview GIF](<Ghost/ANIMATE_PALADIN_MACESHIELD_GHOST_FLOAT.gif>) loops with 170/160 ms durations. The source is approved, but this is a review-required candidate, not an active animation. See the registry for alpha, transform, hashes and actual QA, and the [shared ghost plan](<../Ghost Character Visual Plan.md>) for lifecycle decisions. Appearance and exit artwork are not provided by the float sheet. Workspace paths are not Godot `res://` paths.

## Skill and status visuals

The tables below list existing `RENDERED` PNGs recorded in a registry or, for basic effects without a registry, in the linked design. Dimensions and timing are checked against the native PNG and matching GIF where available; GIF values are **preview settings**, not gameplay cadence. Status is transcribed from the nearest recorded entry or explicitly marked for review. World transforms, precise anchors, playback transitions and Godot runtime remain untested unless a linked record says otherwise. Missing and optional work is called out instead of guessed.

### Basic Mace Attack

Use the appropriate grounded/moving/airborne body action and detached motion and hit effects. Follow the actual hit event; effect frames do not deal damage.

Design: [Paladin Attack Effect.md](<Skills/Basic Mace Attack/Paladin Attack Effect.md>).

| Component | Native sheet | Frame grid | Decoded GIF preview | Recorded status |
| --- | --- | --- | --- | --- |
| `Impact` | [RENDERED_PALADIN_MACESHIELD_ATTACK_HIT_EFFECT.png](<Skills/Basic Mace Attack/Impact/RENDERED_PALADIN_MACESHIELD_ATTACK_HIT_EFFECT.png>) | 4 x 64x64 | 50 ms/frame, once | see skill design/QA |
| `Motion` | [RENDERED_PALADIN_MACESHIELD_ATTACK_MOTION_EFFECT.png](<Skills/Basic Mace Attack/Motion/RENDERED_PALADIN_MACESHIELD_ATTACK_MOTION_EFFECT.png>) | 4 x 64x64 | 50 ms/frame, once | see skill design/QA |

### Guard

Swipe and hold locks the guard direction. Raise once, then hold or choose a guarded forward/backward walk; release lowers once. Movement is enabled only while fully raised, and moving backward does not turn facing. No blue impact glint or extra bash is implied.

Design: [Guard Skill.md](<Skills/Guard/Guard Skill.md>).

Artwork registry: [paladin_maceshield_guard_animations.json](<Skills/Guard/paladin_maceshield_guard_animations.json>).

| Component | Native sheet | Frame grid | Decoded GIF preview | Recorded status |
| --- | --- | --- | --- | --- |
| `guard_raise` | [RENDERED_PALADIN_MACESHIELD_GUARD_RAISE.png](<Skills/Guard/Raise/RENDERED_PALADIN_MACESHIELD_GUARD_RAISE.png>) | 8 x 64x64 | 100 ms/frame, once | source approved exported review required |
| `guard_hold` | [RENDERED_PALADIN_MACESHIELD_GUARD_HOLD.png](<Skills/Guard/Hold/RENDERED_PALADIN_MACESHIELD_GUARD_HOLD.png>) | 8 x 64x64 | 100 ms/frame, loop | source approved exported review required |
| `guard_move_forward` | [RENDERED_PALADIN_MACESHIELD_GUARD_MOVE_FORWARD.png](<Skills/Guard/Move Forward/RENDERED_PALADIN_MACESHIELD_GUARD_MOVE_FORWARD.png>) | 8 x 64x64 | 100 ms/frame, loop | source approved exported review required |
| `guard_move_backward` | [RENDERED_PALADIN_MACESHIELD_GUARD_MOVE_BACKWARD.png](<Skills/Guard/Move Backward/RENDERED_PALADIN_MACESHIELD_GUARD_MOVE_BACKWARD.png>) | 8 x 64x64 | 100 ms/frame, loop | source approved exported review required |
| `guard_lower` | [RENDERED_PALADIN_MACESHIELD_GUARD_LOWER.png](<Skills/Guard/Lower/RENDERED_PALADIN_MACESHIELD_GUARD_LOWER.png>) | 8 x 64x64 | 100 ms/frame, once | source approved exported review required |

### Purge Heal

Grounded raise -> hold with silver mace glow -> release/recovery. On a valid enemy hit, show the direct silver enemy strike and the green self-heal particles; use shared stun only when actually applied. Invalid target cancels without damage/healing; attachment and transition markers are unverified.

Design: [Purge Heal Skill.md](<Skills/Purge Heal/Purge Heal Skill.md>).

Artwork registry: [paladin_maceshield_purgeheal_animations.json](<Skills/Purge Heal/paladin_maceshield_purgeheal_animations.json>).

| Component | Native sheet | Frame grid | Decoded GIF preview | Recorded status |
| --- | --- | --- | --- | --- |
| `purge_heal_raise` | [RENDERED_PALADIN_MACESHIELD_PURGEHEAL_RAISE.png](<Skills/Purge Heal/Raise/RENDERED_PALADIN_MACESHIELD_PURGEHEAL_RAISE.png>) | 8 x 64x64 | 100 ms/frame, once | review required |
| `purge_heal_hold` | [RENDERED_PALADIN_MACESHIELD_PURGEHEAL_HOLD.png](<Skills/Purge Heal/Hold/RENDERED_PALADIN_MACESHIELD_PURGEHEAL_HOLD.png>) | 8 x 64x64 | 100 ms/frame, loop | review required |
| `purge_heal_release_recover` | [RENDERED_PALADIN_MACESHIELD_PURGEHEAL_RELEASE_RECOVER.png](<Skills/Purge Heal/Release Recover/RENDERED_PALADIN_MACESHIELD_PURGEHEAL_RELEASE_RECOVER.png>) | 8 x 64x64 | 100 ms/frame, once | review required |
| `purge_heal_mace_glow` | [RENDERED_PALADIN_MACESHIELD_PURGEHEAL_MACE_GLOW.png](<Skills/Purge Heal/Mace Glow/RENDERED_PALADIN_MACESHIELD_PURGEHEAL_MACE_GLOW.png>) | 8 x 64x64 | 100 ms/frame, loop | review required |
| `purge_heal_enemy_strike` | [RENDERED_PALADIN_MACESHIELD_PURGEHEAL_ENEMY_STRIKE_SILVER.png](<Skills/Purge Heal/Enemy Strike/RENDERED_PALADIN_MACESHIELD_PURGEHEAL_ENEMY_STRIKE_SILVER.png>) | 8 x 64x64 | 100 ms/frame, once | review required |
| `purge_heal_self_heal` | [RENDERED_PALADIN_MACESHIELD_PURGEHEAL_SELF_HEAL.png](<Skills/Purge Heal/Self Heal/RENDERED_PALADIN_MACESHIELD_PURGEHEAL_SELF_HEAL.png>) | 8 x 64x64 | 100 ms/frame, once | review required |

### Divine Oath

Reuse the compatible raised-mace body action with a silver pulse. Hold without a selected target uses Paladin; otherwise select an eligible ally. On delivery a separate silver hammer descends toward the recipient, an impact plays once and an empowerment glint follows for the actual buff. Use shared stun only on successful stuns.

Design: [Divine Oath Skill.md](<Skills/Divine Oath/Divine Oath Skill.md>).

Artwork registry: [paladin_maceshield_divineoath_animations.json](<Skills/Divine Oath/paladin_maceshield_divineoath_animations.json>).

| Component | Native sheet | Frame grid | Decoded GIF preview | Recorded status |
| --- | --- | --- | --- | --- |
| `mace_pulse` | [RENDERED_PALADIN_MACESHIELD_DIVINEOATH_MACE_PULSE_SILVER.png](<Skills/Divine Oath/Mace Pulse/RENDERED_PALADIN_MACESHIELD_DIVINEOATH_MACE_PULSE_SILVER.png>) | 8 x 64x64 | 100 ms/frame, loop | review required |
| `impact` | [RENDERED_PALADIN_MACESHIELD_DIVINEOATH_IMPACT_SILVER.png](<Skills/Divine Oath/Impact/RENDERED_PALADIN_MACESHIELD_DIVINEOATH_IMPACT_SILVER.png>) | 8 x 64x64 | 100 ms/frame, once | review required |
| `empowerment_glint` | [RENDERED_PALADIN_MACESHIELD_DIVINEOATH_EMPOWERMENT_GLINT_SILVER.png](<Skills/Divine Oath/Empowerment Glint/RENDERED_PALADIN_MACESHIELD_DIVINEOATH_EMPOWERMENT_GLINT_SILVER.png>) | 8 x 64x64 | 100 ms/frame, loop | review required |
| `holy_hammer` | [RENDERED_PALADIN_MACESHIELD_DIVINEOATH_HOLY_HAMMER_SILVER.png](<Skills/Divine Oath/Holy Hammer/RENDERED_PALADIN_MACESHIELD_DIVINEOATH_HOLY_HAMMER_SILVER.png>) | 8 x 64x64 | 100 ms/frame, once | review required |

### Battle Banner

Grounded mace-raise activation precedes an independently animated banner attached behind Paladin: appearance once, waving loop, disappearance once. Four approved particle-cluster variants are separate one-shots: spawn staggered clusters around the current Paladin position; once born each remains in world space and its baked white dots rise/fade. Stop births on expiry and let existing clusters finish; do not treat particles as heal ticks. Spawn rate, area, cap, back offset and banner registration require testing.

Design: [Battle Banner Skill.md](<Skills/Battle Banner/Battle Banner Skill.md>).

Artwork registry: [paladin_maceshield_battlebanner_animations.json](<Skills/Battle Banner/paladin_maceshield_battlebanner_animations.json>).

| Component | Native sheet | Frame grid | Decoded GIF preview | Recorded status |
| --- | --- | --- | --- | --- |
| `waving` | [RENDERED_PALADIN_MACESHIELD_BATTLEBANNER_WAVING.png](<Skills/Battle Banner/Waving/RENDERED_PALADIN_MACESHIELD_BATTLEBANNER_WAVING.png>) | 8 x 64x64 | 100 ms/frame, loop | review required |
| `appearance` | [RENDERED_PALADIN_MACESHIELD_BATTLEBANNER_APPEARANCE.png](<Skills/Battle Banner/Appearance/RENDERED_PALADIN_MACESHIELD_BATTLEBANNER_APPEARANCE.png>) | 8 x 64x64 | 100 ms/frame, once | review required |
| `disappearance` | [RENDERED_PALADIN_MACESHIELD_BATTLEBANNER_DISAPPEARANCE.png](<Skills/Battle Banner/Disappearance/RENDERED_PALADIN_MACESHIELD_BATTLEBANNER_DISAPPEARANCE.png>) | 8 x 64x64 | 100 ms/frame, once | review required |
| `area_particles_variant_1` | [RENDERED_PALADIN_MACESHIELD_BATTLEBANNER_AREA_PARTICLES_VARIANT_1.png](<Skills/Battle Banner/Area Particles/Variant 1/RENDERED_PALADIN_MACESHIELD_BATTLEBANNER_AREA_PARTICLES_VARIANT_1.png>) | 8 x 64x64 | 150 ms/frame, once | review required |
| `area_particles_variant_2` | [RENDERED_PALADIN_MACESHIELD_BATTLEBANNER_AREA_PARTICLES_VARIANT_2.png](<Skills/Battle Banner/Area Particles/Variant 2/RENDERED_PALADIN_MACESHIELD_BATTLEBANNER_AREA_PARTICLES_VARIANT_2.png>) | 8 x 64x64 | 150 ms/frame, once | review required |
| `area_particles_variant_3` | [RENDERED_PALADIN_MACESHIELD_BATTLEBANNER_AREA_PARTICLES_VARIANT_3.png](<Skills/Battle Banner/Area Particles/Variant 3/RENDERED_PALADIN_MACESHIELD_BATTLEBANNER_AREA_PARTICLES_VARIANT_3.png>) | 8 x 64x64 | 150 ms/frame, once | review required |
| `area_particles_variant_4` | [RENDERED_PALADIN_MACESHIELD_BATTLEBANNER_AREA_PARTICLES_VARIANT_4.png](<Skills/Battle Banner/Area Particles/Variant 4/RENDERED_PALADIN_MACESHIELD_BATTLEBANNER_AREA_PARTICLES_VARIANT_4.png>) | 8 x 64x64 | 150 ms/frame, once | review required |

### Stun

One shared white status animation follows a valid stunned recipient while authoritative stun is active. Reuse it for Purge Heal, Vanguard and Rogue Shock Powder where the status is actually applied; do not duplicate the asset or create additional control events.

Artwork registry: [paladin_maceshield_stun_animations.json](<Skills/Stun/paladin_maceshield_stun_animations.json>).

| Component | Native sheet | Frame grid | Decoded GIF preview | Recorded status |
| --- | --- | --- | --- | --- |
| `stun_loop` | [RENDERED_PALADIN_MACESHIELD_STUN_LOOP_WHITE_V1.png](<Skills/Stun/RENDERED_PALADIN_MACESHIELD_STUN_LOOP_WHITE_V1.png>) | 10 x 64x64 | 100 ms/frame, loop | see registry/QA |

### Vanguard

The selected passive can stun; reuse the shared stun visual when confirmed. No separate contact accent is selected, and activation frequency and conditions remain open.

No dedicated skill folder/registry was found in this workspace snapshot; use the class skill overview and decide whether a separate visual is needed.

## Sound candidates (15 November 2026)

These existing WAVs are **proposed filename-based mappings** unless the user has explicitly confirmed a use below. Audio has not been auditioned or runtime-tested. The links are workspace paths, not Godot `res://` paths. See the [shared audio handoff](<../Godot Sprite Integration Guide.md#character-sound-handoff-15-november-2026>) for event ownership and review.

| Event or use | Existing sound candidate |
| --- | --- |
| Footsteps | [paladin.wav](<../../sounds/Characters/Actions/Footsteps/paladin.wav>) |
| Jump | [Jump.wav](<../../sounds/Characters/Actions/Jump.wav>) |
| Landing | [Fall Impact.wav](<../../sounds/Characters/Actions/Fall Impact.wav>) |
| Dash | [Dash.wav](<../../sounds/Characters/Actions/Dash.wav>) |
| Down | [Paladin.wav](<../../sounds/Characters/Actions/Down/Paladin.wav>) |
| Revival | [Paladin.wav](<../../sounds/Characters/Actions/Revive/Paladin.wav>) |
| Basic mace swing | [Mace Smack.wav](<../../sounds/Characters/Weapon Basic Melee Attack/Mace Smack.wav>) |
| Basic mace hit | [Mace Hit.wav](<../../sounds/Characters/Weapon Basic Melee Impact/Mace Hit.wav>) |
| Purge Heal | [Purge Heal.wav](<../../sounds/Characters/Spells/Impact/Purge Heal.wav>) |
| Guard | [Guard.wav](<../../sounds/Characters/Skill Effects/Guard.wav>) |
| Divine Oath cast | [Divine Oath Cast.wav](<../../sounds/Characters/Skill Effects/Divine Oath Cast.wav>) |
| Divine Oath impact | [Divine Oath Impact.wav](<../../sounds/Characters/Skill Effects/Skill Impact/Divine Oath Impact.wav>) |
| Battle Banner entrance | [Battle Banner Entrance.wav](<../../sounds/Characters/Skill Effects/Battle Banner Entrance.wav>) |
| Battle Banner theme | [Battle Banner Theme.wav](<../../sounds/Characters/Skill Effects/Battle Banner Theme.wav>) |

Purge Heal uses the sound linked above. Vanguard intentionally has no sound cue, as confirmed by the user. Whether the banner theme loops, overlaps or stops at expiry must be auditioned and chosen.

Current WAV files are preferred; the archived matches under `sounds/old` are not separate selected cues. Exact timing, audio mix, loop behavior, overlap, asset import and runtime playback remain unverified.

## Integration checks and unresolved decisions

- Resolve the actual Godot project, copy/import paths, animation resource setup and engine version before writing `res://` references. These workspace paths are not engine paths.
- Read the linked current skill and character source before implementation. Preview timing is not a substitute for input, movement, damage, healing, status or cooldown decisions.
- Verify attachments, selected facing, native-scale legibility, animation seams, state transitions, pause/interruption, cleanup and multiple concurrent instances. Record any tests actually performed; this document does not establish Godot or live-playback validation.
- Cosmetic particles and sprites never create extra gameplay deliveries. Preserve approved assets, flag missing/review-required art, and use any multiplayer authority rules selected for the actual project.

## Locomotion loop continuity (14 November 2026)

Frame 1 and the final frame must show distinct phases of the same movement cycle. In a zero-indexed eight-frame clip, frame 7 should lead into frame 0 at the same cadence as the other transitions. Use a distinct motion phase in every frame. Small color or detail changes alone do not make a repeated pose distinct. Track each leg through contact, support, lift and swing across the seam. For creatures with more than two legs, track the leg groups. For hovering creatures, continue the hover motion across the seam. Check the source and exported frames, then watch several repetitions at the intended playback speed. Apply this rule to new and revised locomotion loops. Use it when reviewing existing exports and record any failed checks before planning replacements.




The user selected the approved-source Move V7 as the current QA walk on 17 November 2026; its native export remains review-required.
