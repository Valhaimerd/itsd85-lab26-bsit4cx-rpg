# Archer Godot integration

Snapshot: 13 November 2026. Workspace paths below are relative to this class directory; they are not `res://` paths. This is integration guidance, not implemented gameplay. Assets marked for review must not be treated as runtime-verified.

[Shared integration guide](<../Godot Sprite Integration Guide.md>) - [Character registry](<archer_bow_animations.json>) - [Identity](<Archer Bow Identity.md>) - [Preset](<Archer Bow Preset.md>) - [Skill overview](<Skills/Archer Skills.md>)

## Character body actions

The Archer idle record proposes local root (32, 58); verify it for each action before use.

Grounded bow draw enters one of forward/up/down aim holds; on firing, use the single approved shared bow-release recovery. Keep selected facing/aim and check the known angle-to-release snap. Kick is grounded and separate; there is no castable bow weapon skill. Bowstring and transitions require native and runtime review.

All listed character-registry sheets are horizontal rows of 64 x 64 native cells. Frame indices are zero-based native-sheet cells; fps/loop values are registry animation settings or preview targets, not proof of gameplay timing. "See registry/QA" means no status was captured on this action row, not that it passed review. Registry-listed alternatives are not automatically the active choice.

| Action | Native sheet | Frame indices | Recorded timing / playback | Status |
| --- | --- | --- | --- | --- |
| `idle` | [RENDERED_ARCHER_BOW_IDLE_V10.png](<Idle/RENDERED_ARCHER_BOW_IDLE_V10.png>) | 0-7 | 6 fps, loop | approved source exported native review required |
| `move` | [RENDERED_ARCHER_BOW_MOVE_V3.png](<Move/RENDERED_ARCHER_BOW_MOVE_V3.png>) | 0, 1, 2, 3, 4, 5, 6, 7 | 10 fps, loop | user-selected newest; native and runtime review required |
| `jump` | [RENDERED_ARCHER_BOW_JUMP.png](<Jump/RENDERED_ARCHER_BOW_JUMP.png>) | 0-7 | 10 fps, once, hold final frame | approved source exported review required |
| `fall` | [RENDERED_ARCHER_BOW_FALL.png](<Fall/RENDERED_ARCHER_BOW_FALL.png>) | 0-7 | 8 fps, loop | approved source exported review required |
| `sneak` | [RENDERED_ARCHER_BOW_SNEAK.png](<Sneak/RENDERED_ARCHER_BOW_SNEAK.png>) | 0-7 | 8 fps, once, hold final frame | approved source exported review required |
| `stand_up` | [RENDERED_ARCHER_BOW_STAND_UP.png](<Stand Up/RENDERED_ARCHER_BOW_STAND_UP.png>) | 0-7 | 8 fps, once | approved source exported review required |
| `kick` | [RENDERED_ARCHER_BOW_KICK_V2.png](<Kick/RENDERED_ARCHER_BOW_KICK_V2.png>) | 0-7 | 10 fps, once | approved source exported review required |
| `bow_draw` | [RENDERED_ARCHER_BOW_BOW_DRAW.png](<Bow Draw/RENDERED_ARCHER_BOW_BOW_DRAW.png>) | 0-7 | 10 fps, once, hold final frame until aim state | approved source exported review required |
| `aim_hold_forward` | [RENDERED_ARCHER_BOW_AIM_HOLD_FORWARD_V2.png](<Aim Hold Forward/RENDERED_ARCHER_BOW_AIM_HOLD_FORWARD_V2.png>) | 0-7 | 6 fps, loop | approved source exported review required |
| `aim_hold_up` | [RENDERED_ARCHER_BOW_AIM_HOLD_UP.png](<Aim Hold Up/RENDERED_ARCHER_BOW_AIM_HOLD_UP.png>) | 0-7 | 6 fps, loop | approved source exported review required |
| `aim_hold_down` | [RENDERED_ARCHER_BOW_AIM_HOLD_DOWN.png](<Aim Hold Down/RENDERED_ARCHER_BOW_AIM_HOLD_DOWN.png>) | 0-7 | 6 fps, loop | approved source exported review required |
| `bow_release` | [RENDERED_ARCHER_BOW_BOW_RELEASE.png](<Bow Release/RENDERED_ARCHER_BOW_BOW_RELEASE.png>) | 0-7 | 10 fps, one-shot after firing; hold-to-recovery entry and projectile timing unimplemented and require testing | approved source exported review required |
| `dash` | [RENDERED_ARCHER_BOW_DASH.png](<Dash/RENDERED_ARCHER_BOW_DASH.png>) | 0-7 | 10 fps, once | approved source exported native review required |

## Downed and revival review candidates

The [Archer downed action plan](<Downed/Archer Downed Action Plan.md>) and registry record approved sources with exported review candidates. The V2 loop and revival are selected in the isolated Godot QA scene but remain review-required for production. The collapse endpoint, loop entry and revival entry have visible-bottom rows 57, 59 and 59 respectively; the QA scene supplies action-specific offsets. Breathing, bowstring, anatomical contact and transitions still need visual review. Do not repaint frames silently.

| Candidate | Native sheet | Preview playback |
| --- | --- | --- |
| `down` | [Down](<Downed/Down/RENDERED_ARCHER_BOW_DOWN.png>) | Eight 64 x 64 frames, 100 ms each, once. |
| `downed_loop` | [Downed loop](<Downed/Downed Loop/RENDERED_ARCHER_BOW_DOWNED_LOOP_V2.png>) | Eight 64 x 64 frames, 170/160 ms frame durations, loop. |
| `revived` | [Revived](<Downed/Revived/RENDERED_ARCHER_BOW_REVIVED_V2.png>) | Eight 64 x 64 frames, 100 ms each, once. |

These are workspace paths and preview settings, not Godot resource paths or final gameplay timing. Read the shared downed lifecycle and verify actual gameplay state, grounding, attachments and transitions.

## Ghost float review candidate

[Ghost float native sheet](<Ghost/RENDERED_ARCHER_BOW_GHOST_FLOAT.png>) contains eight 64 x 64 frames; the [preview GIF](<Ghost/ANIMATE_ARCHER_BOW_GHOST_FLOAT.gif>) loops with 170/160 ms durations. The source is approved, but this is a review-required candidate, not an active animation. See the registry for alpha, transform, hashes and actual QA, and the [shared ghost plan](<../Ghost Character Visual Plan.md>) for lifecycle decisions. Appearance and exit artwork are not provided by the float sheet. Workspace paths are not Godot `res://` paths.

## Skill and status visuals

The tables below list existing `RENDERED` PNGs recorded in a registry or, for basic effects without a registry, in the linked design. Dimensions and timing are checked against the native PNG and matching GIF where available; GIF values are **preview settings**, not gameplay cadence. Status is transcribed from the nearest recorded entry or explicitly marked for review. World transforms, precise anchors, playback transitions and Godot runtime remain untested unless a linked record says otherwise. Missing and optional work is called out instead of guessed.

### Basic Bow Arrow

Spawn an independent arrow from the actual bow-release event; game motion sets direction. On eligible collision use the approved half-shaft embedded fade V2, following an enemy or remaining world-anchored in terrain. The older impact-flash and longer embedded version remain historical/review assets; do not automatically mix them or add a hit.

Artwork registry: [archer_bow_arrow_animations.json](<Skills/Basic Bow Arrow/archer_bow_arrow_animations.json>).

| Component | Native sheet | Frame grid | Decoded GIF preview | Recorded status |
| --- | --- | --- | --- | --- |
| `flight` | [RENDERED_ARCHER_BOW_ARROW_FLIGHT.png](<Skills/Basic Bow Arrow/Flight/RENDERED_ARCHER_BOW_ARROW_FLIGHT.png>) | 8 x 64x64 | 100 ms/frame, loop | approved source exported review required |
| `impact` | [RENDERED_ARCHER_BOW_ARROW_IMPACT.png](<Skills/Basic Bow Arrow/Impact/RENDERED_ARCHER_BOW_ARROW_IMPACT.png>) | 8 x 64x64 | 100 ms/frame, once | approved source exported review required |
| `impact_v2` | [RENDERED_ARCHER_BOW_ARROW_IMPACT_V2.png](<Skills/Basic Bow Arrow/Impact/RENDERED_ARCHER_BOW_ARROW_IMPACT_V2.png>) | 4 x 64x64 | 50 ms/frame, once | approved source exported review required |

Embedded-contact candidate: [RENDERED_ARCHER_BOW_ARROW_EMBEDDED_FADE_V2.png](<Skills/Basic Bow Arrow/Embedded Fade/RENDERED_ARCHER_BOW_ARROW_EMBEDDED_FADE_V2.png>). See [shared embedded-fade registry](<../embedded_projectile_fade_animations.json>) and [contact plan](<../Projectile Embedded Fade.md>); contact anchors and runtime reuse remain review-required.

### Basic Kick

Play the grounded kick body action with the separate kick-motion and confirmed-hit effects; contact visuals do not cause damage.

Design: [Archer Attack Effect.md](<Skills/Basic Kick/Archer Attack Effect.md>).

| Component | Native sheet | Frame grid | Decoded GIF preview | Recorded status |
| --- | --- | --- | --- | --- |
| `Impact` | [RENDERED_ARCHER_BOW_ATTACK_HIT_EFFECT.png](<Skills/Basic Kick/Impact/RENDERED_ARCHER_BOW_ATTACK_HIT_EFFECT.png>) | 4 x 64x64 | 50 ms/frame, once | see skill design/QA |
| `Motion` | [RENDERED_ARCHER_BOW_ATTACK_MOTION_EFFECT.png](<Skills/Basic Kick/Motion/RENDERED_ARCHER_BOW_ATTACK_MOTION_EFFECT.png>) | 4 x 64x64 | 50 ms/frame, once | see skill design/QA |

### Power Shot

Reuse the relevant prepared-arrow and mark effects; the selected basic-arrow embedded fade V2 may be reused for the red-tipped projectile because its tip is buried, but alignment and reuse remain untested. The mark follows the affected target while authoritative status applies.

Artwork registry: [archer_bow_power_shot_animations.json](<Skills/Power Shot/archer_bow_power_shot_animations.json>).

| Component | Native sheet | Frame grid | Decoded GIF preview | Recorded status |
| --- | --- | --- | --- | --- |
| `marked_target` | [RENDERED_ARCHER_BOW_POWER_SHOT_MARKED_TARGET.png](<Skills/Power Shot/Marked Target/RENDERED_ARCHER_BOW_POWER_SHOT_MARKED_TARGET.png>) | 8 x 64x64 | 100 ms/frame, loop | approved source exported review required |
| `flight` | [RENDERED_ARCHER_BOW_POWER_SHOT_FLIGHT.png](<Skills/Power Shot/Flight/RENDERED_ARCHER_BOW_POWER_SHOT_FLIGHT.png>) | 8 x 64x64 | 100 ms/frame, loop | approved source exported review required |
| `impact` | [RENDERED_ARCHER_BOW_POWER_SHOT_IMPACT.png](<Skills/Power Shot/Impact/RENDERED_ARCHER_BOW_POWER_SHOT_IMPACT.png>) | 8 x 64x64 | 100 ms/frame, once | approved source exported review required |

### Barrage

Aim locks and the committed volley automatically launches three standard arrows 0.25 seconds apart without consuming ammunition. Restart the same standard release animation on each shot; let the third complete recovery. The attached blue appearance/loop/disappearance remains through the three shots and fades after. Actual transition, emission and runtime behavior need review.

Artwork registry: [archer_bow_barrage_animations.json](<Skills/Barrage/archer_bow_barrage_animations.json>).

| Component | Native sheet | Frame grid | Decoded GIF preview | Recorded status |
| --- | --- | --- | --- | --- |
| `appearance_v2` | [RENDERED_ARCHER_BOW_BARRAGE_APPEARANCE_V2.png](<Skills/Barrage/Appearance/RENDERED_ARCHER_BOW_BARRAGE_APPEARANCE_V2.png>) | 8 x 64x64 | 100 ms/frame, once | approved source exported review required |
| `loop_v2` | [RENDERED_ARCHER_BOW_BARRAGE_LOOP_V2.png](<Skills/Barrage/Loop/RENDERED_ARCHER_BOW_BARRAGE_LOOP_V2.png>) | 8 x 64x64 | 100 ms/frame, loop | approved source exported review required |
| `disappearance_v2` | [RENDERED_ARCHER_BOW_BARRAGE_DISAPPEARANCE_V2.png](<Skills/Barrage/Disappearance/RENDERED_ARCHER_BOW_BARRAGE_DISAPPEARANCE_V2.png>) | 8 x 64x64 | 100 ms/frame, once | approved source exported review required |

### Rain of Arrows

Use skill-specific bundle draw/hold/firing and independent bundled flight; firing is restarted for the three launches at the documented 0.35-second interval. Repeated falling-arrow instances and their embedded contact are separate from the body; game-side movement, chosen-area targeting, variant brightness and authoritative hits remain distinct. Spawn rates and geometry need final rules.

Artwork registry: [archer_bow_rain_of_arrows_animations.json](<Skills/Rain of Arrows/archer_bow_rain_of_arrows_animations.json>).

| Component | Native sheet | Frame grid | Decoded GIF preview | Recorded status |
| --- | --- | --- | --- | --- |
| `aim_hold` | [RENDERED_ARCHER_BOW_RAINOFARROWS_AIM_HOLD.png](<Skills/Rain of Arrows/Aim Hold/RENDERED_ARCHER_BOW_RAINOFARROWS_AIM_HOLD.png>) | 8 x 64x64 | 170, 160, 170, 170, 160, 170, 170, 160 ms, loop | approved source exported review required |
| `bundle_draw` | [RENDERED_ARCHER_BOW_RAINOFARROWS_BUNDLE_DRAW.png](<Skills/Rain of Arrows/Bundle Draw/RENDERED_ARCHER_BOW_RAINOFARROWS_BUNDLE_DRAW.png>) | 8 x 64x64 | 100 ms/frame, once | approved source exported review required |
| `bundle_firing` | [RENDERED_ARCHER_BOW_RAINOFARROWS_BUNDLE_FIRING.png](<Skills/Rain of Arrows/Bundle Firing/RENDERED_ARCHER_BOW_RAINOFARROWS_BUNDLE_FIRING.png>) | 8 x 64x64 | 100 ms/frame, once | approved source exported review required |
| `bundle_flight` | [RENDERED_ARCHER_BOW_RAINOFARROWS_BUNDLE_FLIGHT.png](<Skills/Rain of Arrows/Bundle Flight/RENDERED_ARCHER_BOW_RAINOFARROWS_BUNDLE_FLIGHT.png>) | 4 x 64x64 | 100 ms/frame, loop | approved source exported review required |
| `falling_arrow` | [RENDERED_ARCHER_BOW_RAINOFARROWS_FALLING_ARROW.png](<Skills/Rain of Arrows/Falling Arrow/RENDERED_ARCHER_BOW_RAINOFARROWS_FALLING_ARROW.png>) | 4 x 64x64 | 100 ms/frame, loop | approved source exported review required |
| `embedded_impact` | [RENDERED_ARCHER_BOW_RAINOFARROWS_EMBEDDED_IMPACT.png](<Skills/Rain of Arrows/Embedded Impact/RENDERED_ARCHER_BOW_RAINOFARROWS_EMBEDDED_IMPACT.png>) | 8 x 64x64 | 100 ms/frame, once | approved source exported review required |

### Rhythm

No dedicated buff visual is selected; a compact cue is only a proposal. Do not create or automatically display a new effect without a decision.

No dedicated skill folder/registry was found in this workspace snapshot; use the class skill overview and decide whether a separate visual is needed.

## Sound candidates (15 November 2026)

These existing WAVs are **proposed filename-based mappings** unless the user has explicitly confirmed a use below. Audio has not been auditioned or runtime-tested. The links are workspace paths, not Godot `res://` paths. See the [shared audio handoff](<../Godot Sprite Integration Guide.md#character-sound-handoff-15-november-2026>) for event ownership and review.

| Event or use | Existing sound candidate |
| --- | --- |
| Footsteps | [archer.wav](<../../sounds/Characters/Actions/Footsteps/archer.wav>) |
| Jump | [Jump.wav](<../../sounds/Characters/Actions/Jump.wav>) |
| Landing | [Fall Impact.wav](<../../sounds/Characters/Actions/Fall Impact.wav>) |
| Dash | [Dash.wav](<../../sounds/Characters/Actions/Dash.wav>) |
| Down | [Archer.wav](<../../sounds/Characters/Actions/Down/Archer.wav>) |
| Revival | [Archer.wav](<../../sounds/Characters/Actions/Revive/Archer.wav>) |
| Bow draw | [Bow Draw.wav](<../../sounds/Characters/Projectile Release/Bow Draw.wav>) |
| Arrow release | [Bow Release.wav](<../../sounds/Characters/Projectile Release/Bow Release.wav>) |
| Arrow impact | [Arrow Impact.wav](<../../sounds/Characters/Projectile Impact/Arrow Impact.wav>) |
| Grounded kick | [Kick.wav](<../../sounds/Characters/Weapon Basic Melee Attack/Kick.wav>) |
| Kick hit | [Kick Hit.wav](<../../sounds/Characters/Weapon Basic Melee Impact/Kick Hit.wav>) |
| Power Shot buff | [Power Shot Buff.wav](<../../sounds/Characters/Skill Effects/Power Shot Buff.wav>) |
| Barrage | [Barrage.wav](<../../sounds/Characters/Skill Effects/Barrage.wav>) |
| Rain of Arrows release | [Rain of Arrows Release.wav](<../../sounds/Characters/Skill Effects/Rain of Arrows Release.wav>) |
| Skill arrow impact | [Arrow Impact.wav](<../../sounds/Characters/Skill Effects/Skill Impact/Arrow Impact.wav>) |

Rhythm intentionally has no sound cue, as confirmed by the user. The two Arrow Impact WAV files have identical SHA-256 hashes; avoid treating them as two layered sounds.

Current WAV files are preferred; the archived matches under `sounds/old` are not separate selected cues. Exact timing, audio mix, loop behavior, overlap, asset import and runtime playback remain unverified.

## Integration checks and unresolved decisions

- Resolve the actual Godot project, copy/import paths, animation resource setup and engine version before writing `res://` references. These workspace paths are not engine paths.
- Read the linked current skill and character source before implementation. Preview timing is not a substitute for input, movement, damage, healing, status or cooldown decisions.
- Verify attachments, selected facing, native-scale legibility, animation seams, state transitions, pause/interruption, cleanup and multiple concurrent instances. Record any tests actually performed; this document does not establish Godot or live-playback validation.
- Cosmetic particles and sprites never create extra gameplay deliveries. Preserve approved assets, flag missing/review-required art, and use any multiplayer authority rules selected for the actual project.

## Locomotion loop continuity (14 November 2026)

Frame 1 and the final frame must show distinct phases of the same movement cycle. In a zero-indexed eight-frame clip, frame 7 should lead into frame 0 at the same cadence as the other transitions. Use a distinct motion phase in every frame. Small color or detail changes alone do not make a repeated pose distinct. Track each leg through contact, support, lift and swing across the seam. For creatures with more than two legs, track the leg groups. For hovering creatures, continue the hover motion across the seam. Check the source and exported frames, then watch several repetitions at the intended playback speed. Apply this rule to new and revised locomotion loops. Use it when reviewing existing exports and record any failed checks before planning replacements.




The user approved `ARCHER_BOW_MOVE_V3` on 15 November 2026. Its [export](<Move/ARCHER_BOW_MOVE_V3 Export.md>) is review-required; the previously listed animation remains in place while color, gait and playback are checked; its own review status still applies.
