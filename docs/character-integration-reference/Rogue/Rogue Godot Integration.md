# Rogue Godot integration

Snapshot: 13 November 2026. Workspace paths below are relative to this class directory; they are not `res://` paths. This is integration guidance, not implemented gameplay. Assets marked for review must not be treated as runtime-verified.

[Shared integration guide](<../Godot Sprite Integration Guide.md>) - [Character registry](<rogue_dual_daggers_animations.json>) - [Identity](<Rogue Dual Daggers Identity.md>) - [Preset](<Rogue Dual Daggers Preset.md>) - [Skill overview](<Skills/Rogue Skills.md>)

## Character body actions

The Rogue preset targets local root (32, 58); its actual placement and action-specific attachment must be verified.

Basic attacks throw two separate daggers, with stationary, moving and airborne body variants sharing the release timeline. Preserve empty-hand recovery and equipment return without spawning extra daggers. Normal gameplay owns movement and gravity. Swipe is separate from the shared dash; their visual reuse has not been selected.

All listed character-registry sheets are horizontal rows of 64 x 64 native cells. Frame indices are zero-based native-sheet cells; fps/loop values are registry animation settings or preview targets, not proof of gameplay timing. "See registry/QA" means no status was captured on this action row, not that it passed review. Registry-listed alternatives are not automatically the active choice.

| Action | Native sheet | Frame indices | Recorded timing / playback | Status |
| --- | --- | --- | --- | --- |
| `idle` | [RENDERED_ROGUE_DUALDAGGERS_IDLE.png](<Idle/RENDERED_ROGUE_DUALDAGGERS_IDLE.png>) | 0, 1, 2, 3, 4, 5, 6, 7 | 6 fps, loop | review required |
| `move` | [RENDERED_ROGUE_DUALDAGGERS_MOVE_V3.png](<Move/RENDERED_ROGUE_DUALDAGGERS_MOVE_V3.png>) | 0, 1, 2, 3, 4, 5, 6, 7 | 10 fps, loop | user-selected newest; native and runtime review required |
| `jump` | [RENDERED_ROGUE_DUALDAGGERS_JUMP_ALIGN_V2.png](<Jump/RENDERED_ROGUE_DUALDAGGERS_JUMP_ALIGN_V2.png>) | 0, 1, 2, 3 | 10 fps, once | review required |
| `fall` | [RENDERED_ROGUE_DUALDAGGERS_FALL_ALIGN_V2.png](<Fall/RENDERED_ROGUE_DUALDAGGERS_FALL_ALIGN_V2.png>) | 0, 1, 2, 3 | 8 fps, loop | review required |
| `attack` | [RENDERED_ROGUE_DUALDAGGERS_ATTACK.png](<Attack/RENDERED_ROGUE_DUALDAGGERS_ATTACK.png>) | 0, 1, 2, 3, 4, 5, 6, 7 | 10 fps, once | review required |
| `attack_move_forward` | [RENDERED_ROGUE_DUALDAGGERS_ATTACK_MOVE_FORWARD.png](<Attack Move Forward/RENDERED_ROGUE_DUALDAGGERS_ATTACK_MOVE_FORWARD.png>) | 0, 1, 2, 3, 4, 5, 6, 7 | 10 fps, once | review required |
| `attack_move_backward` | [RENDERED_ROGUE_DUALDAGGERS_ATTACK_MOVE_BACKWARD.png](<Attack Move Backward/RENDERED_ROGUE_DUALDAGGERS_ATTACK_MOVE_BACKWARD.png>) | 0, 1, 2, 3, 4, 5, 6, 7 | 10 fps, once | review required |
| `attack_airborne` | [RENDERED_ROGUE_DUALDAGGERS_ATTACK_AIRBORNE.png](<Attack Airborne/RENDERED_ROGUE_DUALDAGGERS_ATTACK_AIRBORNE.png>) | 0, 1, 2, 3, 4, 5, 6, 7 | 10 fps, once | review required |
| `sneak` | [RENDERED_ROGUE_DUALDAGGERS_SNEAK.png](<Sneak/RENDERED_ROGUE_DUALDAGGERS_SNEAK.png>) | 0, 1, 2, 3, 4, 5 | 8 fps, once | review required |
| `stand_up` | [RENDERED_ROGUE_DUALDAGGERS_STAND_UP.png](<Stand Up/RENDERED_ROGUE_DUALDAGGERS_STAND_UP.png>) | 0, 1, 2, 3, 4, 5 | 8 fps, once | review required |
| `dash` | [RENDERED_ROGUE_DUALDAGGERS_DASH.png](<Dash/RENDERED_ROGUE_DUALDAGGERS_DASH.png>) | 0, 1, 2, 3, 4, 5, 6, 7 | 10 fps, once | review required |

## Downed and revival review candidates

The [class action plan](<Downed/Rogue Downed Action Plan.md>) and registry record approved source exports. The V2 loop and revival are selected in the isolated Godot QA scene but remain review-required for production. The collapse endpoint, loop entry and revival entry have visible-bottom rows 58, 60 and 61 respectively; the QA scene supplies action-specific offsets. Verify anatomical grounding, silhouettes, seams, colors and equipment before production use.

| Action | Native sheet | Preview |
| --- | --- | --- |
| `down` | [Sheet](<Downed/Down/RENDERED_ROGUE_DUALDAGGERS_DOWN.png>) | Eight 64 x 64 frames; 100 ms per frame, once. |
| `downed_loop` | [Sheet](<Downed/Downed Loop/RENDERED_ROGUE_DUALDAGGERS_DOWNED_LOOP_V2.png>) | Eight 64 x 64 frames; 170/160 ms durations, loop. |
| `revived` | [Sheet](<Downed/Revived/RENDERED_ROGUE_DUALDAGGERS_REVIVED_V2.png>) | Eight 64 x 64 frames; 100 ms per frame, once. |

Workspace paths are not `res://` paths; preview timing is not gameplay timing. Preserve approved assets and do not silently move individual frames.

## Ghost float review candidate

[Ghost float native sheet](<Ghost/RENDERED_ROGUE_DUALDAGGERS_GHOST_FLOAT.png>) contains eight 64 x 64 frames; the [preview GIF](<Ghost/ANIMATE_ROGUE_DUALDAGGERS_GHOST_FLOAT.gif>) loops with 170/160 ms durations. The source is approved, but this is a review-required candidate, not an active animation. See the registry for alpha, transform, hashes and actual QA, and the [shared ghost plan](<../Ghost Character Visual Plan.md>) for lifecycle decisions. Appearance and exit artwork are not provided by the float sheet. Workspace paths are not Godot `res://` paths.

## Skill and status visuals

The tables below list existing `RENDERED` PNGs recorded in a registry or, for basic effects without a registry, in the linked design. Dimensions and timing are checked against the native PNG and matching GIF where available; GIF values are **preview settings**, not gameplay cadence. Status is transcribed from the nearest recorded entry or explicitly marked for review. World transforms, precise anchors, playback transitions and Godot runtime remain untested unless a linked record says otherwise. Missing and optional work is called out instead of guessed.

### Basic Dagger

Spawn two independent thrown daggers from the actual release event; use flight and release visuals and the selected embedded-dagger fade at eligible contact. Dagger and contact offsets remain unmeasured; do not duplicate hits on animation changes.

Design: [Rogue Attack Effect.md](<Skills/Basic Dagger/Rogue Attack Effect.md>), [Rogue Basic Dagger Projectile.md](<Skills/Basic Dagger/Rogue Basic Dagger Projectile.md>).

Artwork registry: [rogue_dual_daggers_basicdagger_animations.json](<Skills/Basic Dagger/rogue_dual_daggers_basicdagger_animations.json>).

| Component | Native sheet | Frame grid | Decoded GIF preview | Recorded status |
| --- | --- | --- | --- | --- |
| `flight` | [RENDERED_ROGUE_DUALDAGGERS_BASICDAGGER_FLIGHT.png](<Skills/Basic Dagger/Flight/RENDERED_ROGUE_DUALDAGGERS_BASICDAGGER_FLIGHT.png>) | 8 x 64x64 | 100 ms/frame, loop | approved source exported review required |
| `release` | [RENDERED_ROGUE_DUALDAGGERS_ATTACK_RELEASE_EFFECT.png](<Skills/Basic Dagger/Release/RENDERED_ROGUE_DUALDAGGERS_ATTACK_RELEASE_EFFECT.png>) | 4 x 64x64 | 50 ms/frame, once | approved source exported review required |
| `impact` | [RENDERED_ROGUE_DUALDAGGERS_ATTACK_HIT_EFFECT.png](<Skills/Basic Dagger/Impact/RENDERED_ROGUE_DUALDAGGERS_ATTACK_HIT_EFFECT.png>) | 4 x 64x64 | 50 ms/frame, once | approved source exported review required |

Embedded-contact candidate: [RENDERED_ROGUE_DUALDAGGERS_BASICDAGGER_EMBEDDED_FADE.png](<Skills/Basic Dagger/Embedded Fade/RENDERED_ROGUE_DUALDAGGERS_BASICDAGGER_EMBEDDED_FADE.png>). See [shared embedded-fade registry](<../embedded_projectile_fade_animations.json>) and [contact plan](<../Projectile Embedded Fade.md>); contact anchors and runtime reuse remain review-required.

### Swipe

**Separate Swipe effect:** [native PNG](<Skills/Swipe/Effect/RENDERED_ROGUE_DUALDAGGERS_SWIPE_EFFECT_V1.png>), [GIF](<Skills/Swipe/Effect/ANIMATE_ROGUE_DUALDAGGERS_SWIPE_EFFECT_V1.gif>), [effect registry](<Skills/Swipe/rogue_dual_daggers_swipe_effect_animations.json>). Eight 64 x 64 frames, one-shot preview at 100 ms per frame; **review required**. A same-index, unshifted overlay crosses the face, so attachment and timing are not validated. Keep the visual separate from damage and invulnerability.

The dedicated Swipe body source is approved. Its [native sheet](<Skills/Swipe/RENDERED_ROGUE_DUALDAGGERS_SWIPE.png>) and [GIF preview](<Skills/Swipe/ANIMATE_ROGUE_DUALDAGGERS_SWIPE.gif>) contain eight 64 x 64 frames; the preview plays once at 100 ms per frame. Both remain **review required** for hand/dagger continuity, transitions, color, real-time playback and Godot behavior. See `swipe` in the [animation registry](<rogue_dual_daggers_animations.json>) and the [Swipe plan](<Skills/Swipe/Swipe Skill.md>). The shared dash remains a separate action; do not conflate their gameplay.

### Shock Powder

During target selection Rogue continues ordinary idle/movement. On drag release, show the body throw and launch the white sack with gravity; first eligible enemy/platform contact shows a world-space burst. A tap uses the self-centered burst without a traveling sack. Reuse Paladin's white stun on enemies actually stunned; burst particles do not apply additional stuns.

Local QA now gives tap the same pickup animation and committed delay as the throw before bursting at Rogue. Both branches scale the burst's peak visible width to the gameplay stun-area diameter. See [Rogue Phase 2 QA](../../rogue-phase2-qa.md); visual pickup and burst readability still need review.

Artwork registry: [rogue_dual_daggers_shockpowder_animations.json](<Skills/Shock Powder/rogue_dual_daggers_shockpowder_animations.json>).

| Component | Native sheet | Frame grid | Decoded GIF preview | Recorded status |
| --- | --- | --- | --- | --- |
| `throw` | [RENDERED_ROGUE_DUALDAGGERS_SHOCKPOWDER_THROW.png](<Skills/Shock Powder/Throw/RENDERED_ROGUE_DUALDAGGERS_SHOCKPOWDER_THROW.png>) | 8 x 64x64 | 100 ms/frame, once | approved source exported review required |
| `sack_flight` | [RENDERED_ROGUE_DUALDAGGERS_SHOCKPOWDER_SACK_FLIGHT.png](<Skills/Shock Powder/Sack Flight/RENDERED_ROGUE_DUALDAGGERS_SHOCKPOWDER_SACK_FLIGHT.png>) | 8 x 64x64 | 130, 120, 130, 120, 130, 120, 130, 120 ms, loop | approved source exported review required |
| `powder_burst` | [RENDERED_ROGUE_DUALDAGGERS_SHOCKPOWDER_POWDER_BURST.png](<Skills/Shock Powder/Powder Burst/RENDERED_ROGUE_DUALDAGGERS_SHOCKPOWDER_POWDER_BURST.png>) | 8 x 64x64 | 100 ms/frame, once | approved source exported review required |

Shared stun: [RENDERED_PALADIN_MACESHIELD_STUN_LOOP_WHITE_V1.png](<../Paladin/Skills/Stun/RENDERED_PALADIN_MACESHIELD_STUN_LOOP_WHITE_V1.png>) (Paladin-owned asset; target status, not a second hit).

### Shadowstep

Use distinct departure and arrival effects only at validated teleport endpoints, and root appearance/hold/disappearance on the actual affected target. Follow status lifetime and clean up on removal; do not infer destination safety or create a successful arrival on cancellation.

Design: [Shadowstep Skill.md](<Skills/Shadowstep/Shadowstep Skill.md>).

Artwork registry: [rogue_dual_daggers_shadowstep_animations.json](<Skills/Shadowstep/rogue_dual_daggers_shadowstep_animations.json>).

| Component | Native sheet | Frame grid | Decoded GIF preview | Recorded status |
| --- | --- | --- | --- | --- |
| `departure` | [RENDERED_ROGUE_DUALDAGGERS_SHADOWSTEP_DEPARTURE.png](<Skills/Shadowstep/Departure/RENDERED_ROGUE_DUALDAGGERS_SHADOWSTEP_DEPARTURE.png>) | 8 x 64x64 | 100 ms/frame, once | approved source exported review required |
| `arrival` | [RENDERED_ROGUE_DUALDAGGERS_SHADOWSTEP_ARRIVAL.png](<Skills/Shadowstep/Arrival/RENDERED_ROGUE_DUALDAGGERS_SHADOWSTEP_ARRIVAL.png>) | 8 x 64x64 | 100 ms/frame, once | approved source exported review required |
| `root_appearance` | [RENDERED_ROGUE_DUALDAGGERS_SHADOWSTEP_ROOT_APPEARANCE.png](<Skills/Shadowstep/Root Appearance/RENDERED_ROGUE_DUALDAGGERS_SHADOWSTEP_ROOT_APPEARANCE.png>) | 8 x 64x64 | 100 ms/frame, once | approved source exported review required |
| `root_hold` | [RENDERED_ROGUE_DUALDAGGERS_SHADOWSTEP_ROOT_HOLD.png](<Skills/Shadowstep/Root Hold/RENDERED_ROGUE_DUALDAGGERS_SHADOWSTEP_ROOT_HOLD.png>) | 8 x 64x64 | 100 ms/frame, loop | approved source exported review required |
| `root_disappearance` | [RENDERED_ROGUE_DUALDAGGERS_SHADOWSTEP_ROOT_DISAPPEARANCE.png](<Skills/Shadowstep/Root Disappearance/RENDERED_ROGUE_DUALDAGGERS_SHADOWSTEP_ROOT_DISAPPEARANCE.png>) | 8 x 64x64 | 100 ms/frame, once | approved source exported review required |

### Mutilate

Grounded directional release starts a fast dash toward the target's front, followed by the two-dagger strike, attached dash streaks and silver X. On actual healing show the approved red rising-heal particles. Do not add hits or healing based on effect frames.

Artwork registry: [rogue_dual_daggers_mutilate_animations.json](<Skills/Mutilate/rogue_dual_daggers_mutilate_animations.json>).

| Component | Native sheet | Frame grid | Decoded GIF preview | Recorded status |
| --- | --- | --- | --- | --- |
| `dash` | [RENDERED_ROGUE_DUALDAGGERS_MUTILATE_DASH.png](<Skills/Mutilate/Dash/RENDERED_ROGUE_DUALDAGGERS_MUTILATE_DASH.png>) | 8 x 64x64 | 100 ms/frame, once | approved source exported review required |
| `strike` | [RENDERED_ROGUE_DUALDAGGERS_MUTILATE_STRIKE.png](<Skills/Mutilate/Strike/RENDERED_ROGUE_DUALDAGGERS_MUTILATE_STRIKE.png>) | 8 x 64x64 | 100 ms/frame, once | approved source exported review required |
| `dash_streaks` | [RENDERED_ROGUE_DUALDAGGERS_MUTILATE_DASH_STREAKS.png](<Skills/Mutilate/Dash Streaks/RENDERED_ROGUE_DUALDAGGERS_MUTILATE_DASH_STREAKS.png>) | 8 x 64x64 | 100 ms/frame, once | approved source exported review required |
| `silver_x` | [RENDERED_ROGUE_DUALDAGGERS_MUTILATE_SILVER_X.png](<Skills/Mutilate/Silver X/RENDERED_ROGUE_DUALDAGGERS_MUTILATE_SILVER_X.png>) | 8 x 64x64 | 100 ms/frame, once | approved source exported review required |
| `heal_particle` | [RENDERED_ROGUE_DUALDAGGERS_MUTILATE_HEAL_PARTICLE.png](<Skills/Mutilate/Heal Particle/RENDERED_ROGUE_DUALDAGGERS_MUTILATE_HEAL_PARTICLE.png>) | 8 x 64x64 | 100 ms/frame, once | approved source exported review required |

### Coated Blades

Spawn the approved small skull effect around actually poisoned recipients, not around the caster. While poison persists, stagger instances and allow them to drift behind and fade; on removal stop births and let existing visual-only particles finish. Rate, density, attachment and owner-deletion cleanup remain tuning.

Artwork registry: [rogue_dual_daggers_coatedblades_animations.json](<Skills/Coated Blades/rogue_dual_daggers_coatedblades_animations.json>).

| Component | Native sheet | Frame grid | Decoded GIF preview | Recorded status |
| --- | --- | --- | --- | --- |
| `poison_skull` | [RENDERED_ROGUE_DUALDAGGERS_COATEDBLADES_POISON_SKULL.png](<Skills/Coated Blades/Poison Skull/RENDERED_ROGUE_DUALDAGGERS_COATEDBLADES_POISON_SKULL.png>) | 8 x 64x64 | 100 ms/frame, once | approved source exported review required |

## Sound candidates (15 November 2026)

These existing WAVs are **proposed filename-based mappings** unless the user has explicitly confirmed a use below. Audio has not been auditioned or runtime-tested. The links are workspace paths, not Godot `res://` paths. See the [shared audio handoff](<../Godot Sprite Integration Guide.md#character-sound-handoff-15-november-2026>) for event ownership and review.

| Event or use | Existing sound candidate |
| --- | --- |
| Footsteps | [rogue.wav](<../../sounds/Characters/Actions/Footsteps/rogue.wav>) |
| Jump | [Jump.wav](<../../sounds/Characters/Actions/Jump.wav>) |
| Landing | [Fall Impact.wav](<../../sounds/Characters/Actions/Fall Impact.wav>) |
| Dash | [Dash.wav](<../../sounds/Characters/Actions/Dash.wav>) |
| Down | [Rogue.wav](<../../sounds/Characters/Actions/Down/Rogue.wav>) |
| Revival | [Rogue.wav](<../../sounds/Characters/Actions/Revive/Rogue.wav>) |
| Thrown-dagger release | [Dagger Release.wav](<../../sounds/Characters/Projectile Release/Dagger Release.wav>) |
| Thrown-dagger impact | [Dagger Impact.wav](<../../sounds/Characters/Projectile Impact/Dagger Impact.wav>) |
| Swipe dash | [Swipe Dash.wav](<../../sounds/Characters/Skill Effects/Swipe Dash.wav>) |
| Swipe hit | [Swipe Hit.wav](<../../sounds/Characters/Skill Effects/Skill Impact/Swipe Hit.wav>) |
| Shadowstep | [Shadowstep.wav](<../../sounds/Characters/Skill Effects/Shadowstep.wav>) |
| Mutilate | [Mutilate.wav](<../../sounds/Characters/Skill Effects/Mutilate.wav>) |
| Mutilate impact | [Mutilate Impact.wav](<../../sounds/Characters/Skill Effects/Skill Impact/Mutilate Impact.wav>) |

Coated Blades and Shock Powder intentionally have no sound cues, as confirmed by the user. `Shock Powder Explosion.wav` exists but is not assigned under this decision.

Current WAV files are preferred; the archived matches under `sounds/old` are not separate selected cues. Exact timing, audio mix, loop behavior, overlap, asset import and runtime playback remain unverified.

## Integration checks and unresolved decisions

- Resolve the actual Godot project, copy/import paths, animation resource setup and engine version before writing `res://` references. These workspace paths are not engine paths.
- Read the linked current skill and character source before implementation. Preview timing is not a substitute for input, movement, damage, healing, status or cooldown decisions.
- Verify attachments, selected facing, native-scale legibility, animation seams, state transitions, pause/interruption, cleanup and multiple concurrent instances. Record any tests actually performed; this document does not establish Godot or live-playback validation.
- Cosmetic particles and sprites never create extra gameplay deliveries. Preserve approved assets, flag missing/review-required art, and use any multiplayer authority rules selected for the actual project.

## Locomotion loop continuity (14 November 2026)

Frame 1 and the final frame must show distinct phases of the same movement cycle. In a zero-indexed eight-frame clip, frame 7 should lead into frame 0 at the same cadence as the other transitions. Use a distinct motion phase in every frame. Small color or detail changes alone do not make a repeated pose distinct. Track each leg through contact, support, lift and swing across the seam. For creatures with more than two legs, track the leg groups. For hovering creatures, continue the hover motion across the seam. Check the source and exported frames, then watch several repetitions at the intended playback speed. Apply this rule to new and revised locomotion loops. Use it when reviewing existing exports and record any failed checks before planning replacements.




The user approved `ROGUE_DUALDAGGERS_MOVE_V3` on 15 November 2026. Its [export](<Move/ROGUE_DUALDAGGERS_MOVE_V3 Export.md>) is review-required; the previously listed animation remains in place while color, gait and playback are checked; its own review status still applies.
