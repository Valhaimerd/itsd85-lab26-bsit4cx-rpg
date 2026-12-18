# Warrior Godot integration

Snapshot: 13 November 2026. Workspace paths below are relative to this class directory; they are not `res://` paths. This is integration guidance, not implemented gameplay. Assets marked for review must not be treated as runtime-verified.

[Shared integration guide](<../Godot Sprite Integration Guide.md>) - [Character registry](<warrior_double_axe_animations.json>) - [Identity](<Warrior Double Axe Identity.md>) - [Preset](<Warrior Double Axe Preset.md>) - [Skill overview](<Skills/Warrior Skills.md>)

## Character body actions

The character registry records local anchor (32, 58); confirm its anatomical meaning and placement for each action before use.

Axe sweep has grounded, moving-forward, moving-backward and airborne variants. Retain the same attack phase and already-hit targets across compatible variant changes; gravity continues. Moving backward keeps facing. Shared dash displacement is gameplay-owned. Godot selects the approved 12-frame Whirlwind body. Rendered grip, loop seam, transitions and effect attachment remain review-required. [Warrior runtime manifest](../../warrior-phase2-manifest.json)

All listed character-registry sheets are horizontal rows of 64 x 64 native cells. Frame indices are zero-based native-sheet cells; fps/loop values are registry animation settings or preview targets, not proof of gameplay timing. "See registry/QA" means no status was captured on this action row, not that it passed review. Registry-listed alternatives are not automatically the active choice.

| Action | Native sheet | Frame indices | Recorded timing / playback | Status |
| --- | --- | --- | --- | --- |
| `idle` | [RENDERED_WARRIOR_DOUBLEAXE_IDLE.png](<Idle/RENDERED_WARRIOR_DOUBLEAXE_IDLE.png>) | 0, 1, 2, 3, 4, 5, 6, 7 | 6 fps, loop | see registry/QA |
| `move` | [RENDERED_WARRIOR_DOUBLEAXE_MOVE_V3.png](<Move/RENDERED_WARRIOR_DOUBLEAXE_MOVE_V3.png>) | 0, 1, 2, 3, 4, 5, 6, 7 | 10 fps, loop | user-selected newest; native and runtime review required |
| `sneak` | [RENDERED_WARRIOR_DOUBLEAXE_SNEAK.png](<Sneak/RENDERED_WARRIOR_DOUBLEAXE_SNEAK.png>) | 0, 1, 2, 3, 4, 5 | 8 fps, once | review required |
| `stand_up` | [RENDERED_WARRIOR_DOUBLEAXE_STAND_UP.png](<Stand Up/RENDERED_WARRIOR_DOUBLEAXE_STAND_UP.png>) | 0, 1, 2, 3, 4, 5 | 8 fps, once | review required |
| `jump` | [RENDERED_WARRIOR_DOUBLEAXE_JUMP.png](<Jump/RENDERED_WARRIOR_DOUBLEAXE_JUMP.png>) | 0, 1, 2, 3 | 10 fps, once | review required |
| `fall` | [RENDERED_WARRIOR_DOUBLEAXE_FALL.png](<Fall/RENDERED_WARRIOR_DOUBLEAXE_FALL.png>) | 0, 1, 2, 3 | 8 fps, loop | review required |
| `attack` | [Character runtime manifest](../../character-phase1-manifest.json) | 0, 1, 2, 3, 4, 5, 6, 7 | 10 fps, once | approved COLOR_V1 export |
| `attack_move_forward` | [RENDERED_WARRIOR_DOUBLEAXE_ATTACK_MOVE_FORWARD.png](<Attack Move Forward/RENDERED_WARRIOR_DOUBLEAXE_ATTACK_MOVE_FORWARD.png>) | 0, 1, 2, 3, 4, 5, 6, 7 | 10 fps, once | review required |
| `attack_move_backward` | [RENDERED_WARRIOR_DOUBLEAXE_ATTACK_MOVE_BACKWARD.png](<Attack Move Backward/RENDERED_WARRIOR_DOUBLEAXE_ATTACK_MOVE_BACKWARD.png>) | 0, 1, 2, 3, 4, 5, 6, 7 | 10 fps, once | review required |
| `attack_airborne` | [RENDERED_WARRIOR_DOUBLEAXE_ATTACK_AIRBORNE.png](<Attack Airborne/RENDERED_WARRIOR_DOUBLEAXE_ATTACK_AIRBORNE.png>) | 0, 1, 2, 3, 4, 5, 6, 7 | 10 fps, once | review required |
| `dash` | [RENDERED_WARRIOR_DOUBLEAXE_DASH.png](<Dash/RENDERED_WARRIOR_DOUBLEAXE_DASH.png>) | 0, 1, 2, 3, 4, 5, 6, 7 | 10 fps, once | review required |

## Downed and revival review candidates

[Downed action plan](<Downed/Warrior Downed Action Plan.md>) and the character registry record three approved sources and exported review candidates. They are not active character animations: the loop's occupied bottom is approximately four native pixels higher than the down and revival endpoints, and their transitions and loop breathing need review. Do not silently shift frames or infer that gameplay has been implemented.

| Candidate | Native sheet | Preview playback |
| --- | --- | --- |
| `down` | [Down](<Downed/Down/RENDERED_WARRIOR_DOUBLEAXE_DOWN.png>) | Eight 64 x 64 frames, 100 ms each, once. |
| `downed_loop` | [Downed loop](<Downed/Downed Loop/RENDERED_WARRIOR_DOUBLEAXE_DOWNED_LOOP.png>) | Eight 64 x 64 frames, 170/160 ms frame durations, loop. |
| `revived` | [Revived](<Downed/Revived/RENDERED_WARRIOR_DOUBLEAXE_REVIVED.png>) | Eight 64 x 64 frames, 100 ms each, once. |

These are workspace paths and preview settings, not Godot resource paths or final gameplay timing. Down, loop and successful revival are separate states; early interruption, airborne handling and transitions remain unresolved.

## Ghost float review candidate

[Ghost float native sheet](<Ghost/RENDERED_WARRIOR_DOUBLEAXE_GHOST_FLOAT.png>) contains eight 64 x 64 frames; the [preview GIF](<Ghost/ANIMATE_WARRIOR_DOUBLEAXE_GHOST_FLOAT.gif>) loops with 170/160 ms durations. The source is approved, but this is a review-required candidate, not an active animation. See the registry for alpha, transform, hashes and actual QA, and the [shared ghost plan](<../Ghost Character Visual Plan.md>) for lifecycle decisions. Appearance and exit artwork are not provided by the float sheet. Workspace paths are not Godot `res://` paths.

## Skill and status visuals

**Whirlwind body** uses 12 horizontal 64 × 64 frames at a 15 FPS base rate. The live channel plays at 1.5× the base rate. The manifest records the verified source path and hash. [Native PNG used by Godot](../../../assets/characters/warrior/skills/RENDERED_WARRIOR_DOUBLEAXE_WHIRLWIND.png) · [Warrior runtime manifest](../../warrior-phase2-manifest.json)

**Separate Whirlwind effect:** [native PNG](<Skills/Whirlwind/Effect/RENDERED_WARRIOR_DOUBLEAXE_WHIRLWIND_EFFECT_V1.png>), [GIF](<Skills/Whirlwind/Effect/ANIMATE_WARRIOR_DOUBLEAXE_WHIRLWIND_EFFECT_V1.gif>), [effect registry](<Skills/Whirlwind/warrior_doubleaxe_whirlwind_effect_animations.json>). Eight 64 x 64 frames, looping preview at 100 ms per frame; **review required**. An unshifted overlay overlaps the body/axe, and the first and last binary masks are nearly identical; attachment, layering and loop motion need review. Release or interruption stops the effect; an exit fade remains a separate unimplemented option. Effect frames do not create gameplay hits.

The tables below list existing `RENDERED` PNGs recorded in a registry or, for basic effects without a registry, in the linked design. Dimensions and timing are checked against the native PNG and matching GIF where available; GIF values are **preview settings**, not gameplay cadence. Status is transcribed from the nearest recorded entry or explicitly marked for review. World transforms, precise anchors, playback transitions and Godot runtime remain untested unless a linked record says otherwise. Missing and optional work is called out instead of guessed.

### Basic Axe Attack

The basic swing uses one locally anchored body animation and separate motion/contact effects. Deliver eligible hits once per swing; visual effects add no hits.

Design: [Warrior Attack Effect.md](<Skills/Basic Axe Attack/Warrior Attack Effect.md>).

| Component | Native sheet | Frame grid | Decoded GIF preview | Recorded status |
| --- | --- | --- | --- | --- |
| `Impact` | [RENDERED_WARRIOR_DOUBLEAXE_ATTACK_HIT_EFFECT.png](<Skills/Basic Axe Attack/Impact/RENDERED_WARRIOR_DOUBLEAXE_ATTACK_HIT_EFFECT.png>) | 4 x 64x64 | 50 ms/frame, once | see skill design/QA |
| `Motion` | [RENDERED_WARRIOR_DOUBLEAXE_ATTACK_MOTION_EFFECT.png](<Skills/Basic Axe Attack/Motion/RENDERED_WARRIOR_DOUBLEAXE_ATTACK_MOTION_EFFECT.png>) | 4 x 64x64 | 50 ms/frame, once | see skill design/QA |

### Throw Weapon

Aim/charge while moving or idle, then stop player movement during the throw. Quick tap selects the horizontal movement/facing direction. The axe disappears from hands at release and returns in the final recovery pose while the independently spawned spinning projectile travels under gravity. Collision uses the embedded-axe fade; interrupt before release cancels. Ground/air handoff and event markers require review.

Artwork registry: [warrior_doubleaxe_throwweapon_animations.json](<Skills/Throw Weapon/warrior_doubleaxe_throwweapon_animations.json>).

| Component | Native sheet | Frame grid | Decoded GIF preview | Recorded status |
| --- | --- | --- | --- | --- |
| `ground` | [RENDERED_WARRIOR_DOUBLEAXE_THROWWEAPON_GROUND_THROW.png](<Skills/Throw Weapon/Ground Throw/RENDERED_WARRIOR_DOUBLEAXE_THROWWEAPON_GROUND_THROW.png>) | 8 x 64x64 | 100 ms/frame, once | approved source exported review required |
| `airborne` | [RENDERED_WARRIOR_DOUBLEAXE_THROWWEAPON_AIRBORNE_THROW.png](<Skills/Throw Weapon/Airborne Throw/RENDERED_WARRIOR_DOUBLEAXE_THROWWEAPON_AIRBORNE_THROW.png>) | 8 x 64x64 | 100 ms/frame, once | approved source exported review required |
| `flight` | [RENDERED_WARRIOR_DOUBLEAXE_THROWWEAPON_FLIGHT.png](<Skills/Throw Weapon/Flight/RENDERED_WARRIOR_DOUBLEAXE_THROWWEAPON_FLIGHT.png>) | 8 x 64x64 | 100 ms/frame, loop | approved source exported review required |

Embedded-contact candidate: [RENDERED_WARRIOR_DOUBLEAXE_THROWWEP_EMBEDDED_FADE.png](<Skills/Throw Weapon/Embedded Fade/RENDERED_WARRIOR_DOUBLEAXE_THROWWEP_EMBEDDED_FADE.png>). See [shared embedded-fade registry](<../embedded_projectile_fade_animations.json>) and [contact plan](<../Projectile Embedded Fade.md>); contact anchors and runtime reuse remain review-required.

### Wild Charge

Grounded activation leads to a timed buff, its selected fast-run body action, and separate wind appearance, loop and disappearance. Spawn or attach streaks as specified in the design; stop emission at expiry while existing visual-only streaks fade. Do not force a dash.

Design: [Wild Charge Skill.md](<Skills/Wild Charge/Wild Charge Skill.md>).

Artwork registry: [warrior_doubleaxe_wildcharge_animations.json](<Skills/Wild Charge/warrior_doubleaxe_wildcharge_animations.json>).

| Component | Native sheet | Frame grid | Decoded GIF preview | Recorded status |
| --- | --- | --- | --- | --- |
| `activation` | [RENDERED_WARRIOR_DOUBLEAXE_WILDCHARGE_ACTIVATION.png](<Skills/Wild Charge/Activation/RENDERED_WARRIOR_DOUBLEAXE_WILDCHARGE_ACTIVATION.png>) | 8 x 64x64 | 100 ms/frame, once | approved source exported review required |
| `wind_appearance` | [RENDERED_WARRIOR_DOUBLEAXE_WILDCHARGE_WIND_APPEARANCE.png](<Skills/Wild Charge/Wind Appearance/RENDERED_WARRIOR_DOUBLEAXE_WILDCHARGE_WIND_APPEARANCE.png>) | 8 x 64x64 | 100 ms/frame, once | approved source exported review required |
| `wind_loop` | [RENDERED_WARRIOR_DOUBLEAXE_WILDCHARGE_WIND_LOOP.png](<Skills/Wild Charge/Wind Loop/RENDERED_WARRIOR_DOUBLEAXE_WILDCHARGE_WIND_LOOP.png>) | 8 x 64x64 | 100 ms/frame, loop | approved source exported review required |
| `wind_disappearance` | [RENDERED_WARRIOR_DOUBLEAXE_WILDCHARGE_WIND_DISAPPEARANCE.png](<Skills/Wild Charge/Wind Disappearance/RENDERED_WARRIOR_DOUBLEAXE_WILDCHARGE_WIND_DISAPPEARANCE.png>) | 8 x 64x64 | 100 ms/frame, once | approved source exported review required |
| `run` | [RENDERED_WARRIOR_DOUBLEAXE_WILDCHARGE_RUN_V2.png](<Skills/Wild Charge/Run/RENDERED_WARRIOR_DOUBLEAXE_WILDCHARGE_RUN_V2.png>) | 8 x 64x64 | 100 ms/frame, loop | approved source exported review required |

### Berserker

The stationary cast lasts two seconds at normal action speed. The cast timer plays the stomp at 14 FPS for 0.5 seconds, one planted breath at 8 FPS for 1 second, and the rise at 16 FPS for the last 0.5 seconds. All three clips use the approved idle palette and foot anchor. Cancellation is available through the rise. Completing the cast activates the buff and the separate red pulse and aura. The expiry effect follows the buff’s end.

Artwork registry with source links, hashes and preview measurements. [warrior_doubleaxe_berserker_animations.json](<C:/Users/Valhaimerd/Desktop/resources/character definitions/Warrior/Skills/Berserker/warrior_doubleaxe_berserker_animations.json>)

| Component | Native sheet | Frame grid | Decoded GIF preview | Recorded status |
| --- | --- | --- | --- | --- |
| `stomp` | [RENDERED_WARRIOR_DOUBLEAXE_BERSERKER_STOMP_V4.png](<../../../assets/characters/warrior/skills/RENDERED_WARRIOR_DOUBLEAXE_BERSERKER_STOMP_V4.png>) | 7 × 64 × 64 | 500 ms, once | approved exact V4 set |
| `breathe` | [RENDERED_WARRIOR_DOUBLEAXE_BERSERKER_BREATHE_V4.png](<../../../assets/characters/warrior/skills/RENDERED_WARRIOR_DOUBLEAXE_BERSERKER_BREATHE_V4.png>) | 8 × 64 × 64 | 1000 ms per preview loop, once per cast | approved exact V4 set |
| `rise` | [RENDERED_WARRIOR_DOUBLEAXE_BERSERKER_RISE_V4.png](<../../../assets/characters/warrior/skills/RENDERED_WARRIOR_DOUBLEAXE_BERSERKER_RISE_V4.png>) | 8 × 64 × 64 | 500 ms, once | approved exact V4 set |
| `completion_pulse` | [RENDERED_WARRIOR_DOUBLEAXE_BERSERKER_COMPLETION_PULSE.png](<../../../assets/characters/warrior/skills/RENDERED_WARRIOR_DOUBLEAXE_BERSERKER_COMPLETION_PULSE.png>) | 8 × 64 × 64 | 100 ms/frame, once | approved source exported review required |
| `aura_loop` | [RENDERED_WARRIOR_DOUBLEAXE_BERSERKER_AURA_LOOP.png](<../../../assets/characters/warrior/skills/RENDERED_WARRIOR_DOUBLEAXE_BERSERKER_AURA_LOOP.png>) | 8 × 64 × 64 | 100 ms/frame, loop | approved source exported review required |
| `aura_expiry` | [RENDERED_WARRIOR_DOUBLEAXE_BERSERKER_AURA_EXPIRY.png](<../../../assets/characters/warrior/skills/RENDERED_WARRIOR_DOUBLEAXE_BERSERKER_AURA_EXPIRY.png>) | 8 × 64 × 64 | 100 ms/frame, once | approved source exported review required |

### Killing Spree

No dedicated effect is selected in the current skill overview; confirm whether a visible healing or stack cue is needed before inventing an asset.

No dedicated skill folder/registry was found in this workspace snapshot; use the class skill overview and decide whether a separate visual is needed.

## Sound candidates (15 November 2026)

These existing WAVs are **proposed filename-based mappings** unless the user has explicitly confirmed a use below. Audio has not been auditioned or runtime-tested. The links are workspace paths, not Godot `res://` paths. See the [shared audio handoff](<../Godot Sprite Integration Guide.md#character-sound-handoff-15-november-2026>) for event ownership and review.

| Event or use | Existing sound candidate |
| --- | --- |
| Footsteps | [warrior.wav](<../../sounds/Characters/Actions/Footsteps/warrior.wav>) |
| Jump | [Jump.wav](<../../sounds/Characters/Actions/Jump.wav>) |
| Landing | [Fall Impact.wav](<../../sounds/Characters/Actions/Fall Impact.wav>) |
| Dash | [Dash.wav](<../../sounds/Characters/Actions/Dash.wav>) |
| Down | [Warrior.wav](<../../sounds/Characters/Actions/Down/Warrior.wav>) |
| Revival | [Warrior.wav](<../../sounds/Characters/Actions/Revive/Warrior.wav>) |
| Basic axe swing | [Axe Swing.wav](<../../sounds/Characters/Weapon Basic Melee Attack/Axe Swing.wav>) |
| Basic axe hit | [Axe Hit.wav](<../../sounds/Characters/Weapon Basic Melee Impact/Axe Hit.wav>) |
| Throw Weapon release | [Throw Weapon.wav](<../../sounds/Characters/Skill Effects/Throw Weapon.wav>) |
| Throw Weapon impact | [Throw Weapon Impact.wav](<../../sounds/Characters/Skill Effects/Skill Impact/Throw Weapon Impact.wav>) |
| Wild Charge buff | [Wild Charge Buff.wav](<../../sounds/Characters/Skill Effects/Wild Charge Buff.wav>) |
| Berserker | [Berserker.wav](<../../sounds/Characters/Skill Effects/Berserker.wav>) |
| Whirlwind channel | [Whirlwind Loop.wav](<../../sounds/Characters/Skill Effects/Whirlwind Loop.wav>) |
| Whirlwind hit | [Whirlwind Hit.wav](<../../sounds/Characters/Skill Effects/Skill Impact/Whirlwind Hit.wav>) |

Killing Spree intentionally has no sound cue, as confirmed by the user. Whirlwind is the selected weapon skill; its existing channel and hit sounds are linked above. Actual audio timing and playback remain unverified.

Current WAV files are preferred; the archived matches under `sounds/old` are not separate selected cues. Exact timing, audio mix, loop behavior, overlap, asset import and runtime playback remain unverified.

## Integration checks and unresolved decisions

- Resolve the actual Godot project, copy/import paths, animation resource setup and engine version before writing `res://` references. These workspace paths are not engine paths.
- Read the linked current skill and character source before implementation. Preview timing is not a substitute for input, movement, damage, healing, status or cooldown decisions.
- Verify attachments, selected facing, native-scale legibility, animation seams, state transitions, pause/interruption, cleanup and multiple concurrent instances. Record any tests actually performed; this document does not establish Godot or live-playback validation.
- Cosmetic particles and sprites never create extra gameplay deliveries. Preserve approved assets, flag missing/review-required art, and use any multiplayer authority rules selected for the actual project.

## Locomotion loop continuity (14 November 2026)

Frame 1 and the final frame must show distinct phases of the same movement cycle. In a zero-indexed eight-frame clip, frame 7 should lead into frame 0 at the same cadence as the other transitions. Use a distinct motion phase in every frame. Small color or detail changes alone do not make a repeated pose distinct. Track each leg through contact, support, lift and swing across the seam. For creatures with more than two legs, track the leg groups. For hovering creatures, continue the hover motion across the seam. Check the source and exported frames, then watch several repetitions at the intended playback speed. Apply this rule to new and revised locomotion loops. Use it when reviewing existing exports and record any failed checks before planning replacements.






The user approved `WARRIOR_DOUBLEAXE_MOVE_V3` on 15 November 2026. Its [export](<Move/WARRIOR_DOUBLEAXE_MOVE_V3 Export.md>) is review-required; the previously listed animation remains in place while color, gait and playback are checked; its own review status still applies.
