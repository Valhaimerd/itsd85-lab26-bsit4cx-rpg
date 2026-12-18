# Frost Mage Godot integration

Snapshot: 13 November 2026. Workspace paths below are relative to this class directory; they are not `res://` paths. This is integration guidance, not implemented gameplay. Assets marked for review must not be treated as runtime-verified.

[Shared integration guide](<../Godot Sprite Integration Guide.md>) - [Character registry](<frost_mage_staff_animations.json>) - [Identity](<Frost Mage Staff Identity.md>) - [Preset](<Frost Mage Staff Preset.md>) - [Skill overview](<Skills/Frost Mage Skills.md>)

## Phase 2 planning handoff

See the [Frost Mage Phase 2 integration draft](<C:/Users/Valhaimerd/Desktop/resources/docs/Integrations/FROST-MAGE-PHASE2-INTEGRATION-DRAFT.md>) and [Godot QA handoff](<../../../../../../Dev/ITSD85-Game/itsd-85-game/docs/frost-mage-phase2-qa.md>) for the isolated QA scene, current controls, range guidance, proportional effect sizing, Blizzard's terrain rules, delayed Ice Lance freeze, Winter's Chill and outstanding limitations. Production balance and enemy status integration remain open.

## Character body actions

The character registry records local anchor (32, 58); confirm its anatomical meaning and placement for each action before use.

Use Frost's own approved staff idle and current body registry. Cast enter/hold split one channeling sheet into frames 0-1 and 2-7. Preserve directional attack and jump/fall behavior; animation does not cause motion or damage.

All listed character-registry sheets are horizontal rows of 64 x 64 native cells. Frame indices are zero-based native-sheet cells; fps/loop values are registry animation settings or preview targets, not proof of gameplay timing. "See registry/QA" means no status was captured on this action row, not that it passed review. Registry-listed alternatives are not automatically the active choice.

| Action | Native sheet | Frame indices | Recorded timing / playback | Status |
| --- | --- | --- | --- | --- |
| `idle` | [RENDERED_FROSTMAGE_STAFF_IDLE.png](<Idle/RENDERED_FROSTMAGE_STAFF_IDLE.png>) | 0, 1, 2, 3, 4, 5, 6, 7 | 6 fps, loop | see registry/QA |
| `move` | [RENDERED_FROSTMAGE_STAFF_MOVE_V4.png](<Move/RENDERED_FROSTMAGE_STAFF_MOVE_V4.png>) | 0, 1, 2, 3, 4, 5, 6, 7 | 10 fps, loop | user-selected newest; native and runtime review required |
| `jump` | [RENDERED_FROSTMAGE_STAFF_JUMP_V3.png](<Jump/RENDERED_FROSTMAGE_STAFF_JUMP_V3.png>) | 0, 1, 2, 3 | 10 fps, once, hold final frame as directed  | see registry/QA |
| `fall` | [RENDERED_FROSTMAGE_STAFF_FALL_V3.png](<Fall/RENDERED_FROSTMAGE_STAFF_FALL_V3.png>) | 0, 1, 2, 3 | 8 fps, loop | see registry/QA |
| `sneak` | [RENDERED_FROSTMAGE_STAFF_SNEAK.png](<Sneak/RENDERED_FROSTMAGE_STAFF_SNEAK.png>) | 0, 1, 2, 3, 4, 5 | 8 fps, once, hold final frame as directed  | see registry/QA |
| `stand_up` | [RENDERED_FROSTMAGE_STAFF_STAND_UP.png](<Stand Up/RENDERED_FROSTMAGE_STAFF_STAND_UP.png>) | 0, 1, 2, 3, 4, 5 | 8 fps, once | see registry/QA |
| `attack` | [RENDERED_FROSTMAGE_STAFF_ATTACK.png](<Attack/RENDERED_FROSTMAGE_STAFF_ATTACK.png>) | 0, 1, 2, 3, 4, 5, 6, 7 | 10 fps, once | see registry/QA |
| `attack_move_backward` | [RENDERED_FROSTMAGE_STAFF_ATTACK_MOVE_BACKWARD.png](<Attack Move Backward/RENDERED_FROSTMAGE_STAFF_ATTACK_MOVE_BACKWARD.png>) | 0, 1, 2, 3, 4, 5, 6, 7 | 10 fps, loop | see registry/QA |
| `attack_move_forward` | [RENDERED_FROSTMAGE_STAFF_ATTACK_MOVE_FORWARD.png](<Attack Move Forward/RENDERED_FROSTMAGE_STAFF_ATTACK_MOVE_FORWARD.png>) | 0, 1, 2, 3, 4, 5, 6, 7 | 10 fps, loop | see registry/QA |
| `cast_enter` | [RENDERED_FROSTMAGE_STAFF_CHANNELING.png](<Channeling/RENDERED_FROSTMAGE_STAFF_CHANNELING.png>) | 0, 1 | 8 fps, once | see registry/QA |
| `cast_hold` | [RENDERED_FROSTMAGE_STAFF_CHANNELING.png](<Channeling/RENDERED_FROSTMAGE_STAFF_CHANNELING.png>) | 2, 3, 4, 5, 6, 7 | 6 fps, loop | see registry/QA |
| `cast_release` | [RENDERED_FROSTMAGE_STAFF_CAST_RELEASE.png](<Cast Release/RENDERED_FROSTMAGE_STAFF_CAST_RELEASE.png>) | 0, 1, 2, 3, 4, 5, 6, 7 | 10 fps, once | see registry/QA |
| `dash` | [RENDERED_FROSTMAGE_STAFF_DASH.png](<Dash/RENDERED_FROSTMAGE_STAFF_DASH.png>) | 0, 1, 2, 3, 4, 5, 6, 7 | 10 fps, once | review required |

## Downed and revival review candidates

The [class action plan](<Downed/Frost Mage Downed Action Plan.md>) and registry record approved source exports. All three are review-required candidates, not active animations. The common sample gives visible-bottom y=56 for the down endpoint, y=54 for the loop and y=59 for the revival entry (exclusive); verify actual grounding, silhouettes, seams and equipment before use.

| Action | Native sheet | Preview |
| --- | --- | --- |
| `down` | [Sheet](<Downed/Down/RENDERED_FROSTMAGE_STAFF_DOWN.png>) | Eight 64 x 64 frames; 100 ms per frame, once. |
| `downed_loop` | [Sheet](<Downed/Downed Loop/RENDERED_FROSTMAGE_STAFF_DOWNED_LOOP.png>) | Eight 64 x 64 frames; 170/160 ms durations, loop. |
| `revived` | [Sheet](<Downed/Revived/RENDERED_FROSTMAGE_STAFF_REVIVED.png>) | Eight 64 x 64 frames; 100 ms per frame, once. |

Workspace paths are not `res://` paths; preview timing is not gameplay timing. Preserve approved assets and do not silently move individual frames.

## Ghost float review candidate

[Ghost float native sheet](<Ghost/RENDERED_FROSTMAGE_STAFF_GHOST_FLOAT.png>) contains eight 64 x 64 frames; the [preview GIF](<Ghost/ANIMATE_FROSTMAGE_STAFF_GHOST_FLOAT.gif>) loops with 170/160 ms durations. The source is approved, but this is a review-required candidate, not an active animation. See the registry for alpha, transform, hashes and actual QA, and the [shared ghost plan](<../Ghost Character Visual Plan.md>) for lifecycle decisions. Appearance and exit artwork are not provided by the float sheet. Workspace paths are not Godot `res://` paths.

## Skill and status visuals

The tables below list existing `RENDERED` PNGs recorded in a registry or, for basic effects without a registry, in the linked design. Dimensions and timing are checked against the native PNG and matching GIF where available; GIF values are **preview settings**, not gameplay cadence. Status is transcribed from the nearest recorded entry or explicitly marked for review. World transforms, precise anchors, playback transitions and Godot runtime remain untested unless a linked record says otherwise. Missing and optional work is called out instead of guessed.

### Basic Staff Attack

Use the correct physical staff-sweep body variant and detached motion and contact effects; contact feedback is not a second hit.

Design: [Frost Mage Attack Effect.md](<Skills/Basic Staff Attack/Frost Mage Attack Effect.md>).

| Component | Native sheet | Frame grid | Decoded GIF preview | Recorded status |
| --- | --- | --- | --- | --- |
| `Impact` | [RENDERED_FROSTMAGE_STAFF_ATTACK_HIT_EFFECT.png](<Skills/Basic Staff Attack/Impact/RENDERED_FROSTMAGE_STAFF_ATTACK_HIT_EFFECT.png>) | 4 x 64x64 | 50 ms/frame, once | see skill design/QA |
| `Motion` | [RENDERED_FROSTMAGE_STAFF_ATTACK_MOTION_EFFECT.png](<Skills/Basic Staff Attack/Motion/RENDERED_FROSTMAGE_STAFF_ATTACK_MOTION_EFFECT.png>) | 4 x 64x64 | 50 ms/frame, once | see skill design/QA |

### Icicle

Formation once -> hold loop at the caster emitter -> independent aimed projectile -> one-shot impact on actual contact. Early release before required formation cancels. A successful eligible hit can apply slow. Icicle can also deliver the charged Winter's Chill freeze as the current weapon skill.

Design: [Icicle Skill.md](<Skills/Icicle/Icicle Skill.md>).

Artwork registry: [frost_mage_staff_icicle_animations.json](<Skills/Icicle/frost_mage_staff_icicle_animations.json>).

| Component | Native sheet | Frame grid | Decoded GIF preview | Recorded status |
| --- | --- | --- | --- | --- |
| `formation` | [RENDERED_FROSTMAGE_STAFF_ICICLE_FORMATION.png](<Skills/Icicle/Formation/RENDERED_FROSTMAGE_STAFF_ICICLE_FORMATION.png>) | 8 x 64x64 | 100 ms/frame, once | source approved exported review required |
| `hold` | [RENDERED_FROSTMAGE_STAFF_ICICLE_HOLD.png](<Skills/Icicle/Hold/RENDERED_FROSTMAGE_STAFF_ICICLE_HOLD.png>) | 8 x 64x64 | 100 ms/frame, loop | source approved exported review required |
| `flight` | [RENDERED_FROSTMAGE_STAFF_ICICLE_FLIGHT.png](<Skills/Icicle/Flight/RENDERED_FROSTMAGE_STAFF_ICICLE_FLIGHT.png>) | 8 x 64x64 | 100 ms/frame, loop | source approved exported review required |
| `impact` | [RENDERED_FROSTMAGE_STAFF_ICICLE_IMPACT.png](<Skills/Icicle/Impact/RENDERED_FROSTMAGE_STAFF_ICICLE_IMPACT.png>) | 8 x 64x64 | 100 ms/frame, once | source approved exported review required |

### Frost Nova

Miniature formation/hold leads to an immediate caster-centered flash-freeze burst using the 12-frame one-shot. Apply shared Frozen visuals only when the status is actually applied; the burst is not a separate damage event per frame.

Design: [Frost Nova Skill.md](<Skills/Frost Nova/Frost Nova Skill.md>).

Artwork registry: [frost_mage_staff_frostnova_animations.json](<Skills/Frost Nova/frost_mage_staff_frostnova_animations.json>).

| Component | Native sheet | Frame grid | Decoded GIF preview | Recorded status |
| --- | --- | --- | --- | --- |
| `mini_formation` | [RENDERED_FROSTMAGE_STAFF_FROSTNOVA_MINI_FORMATION.png](<Skills/Frost Nova/Mini Formation/RENDERED_FROSTMAGE_STAFF_FROSTNOVA_MINI_FORMATION.png>) | 8 x 64x64 | 100 ms/frame, once | source approved exported review required |
| `mini_hold` | [RENDERED_FROSTMAGE_STAFF_FROSTNOVA_MINI_HOLD.png](<Skills/Frost Nova/Mini Hold/RENDERED_FROSTMAGE_STAFF_FROSTNOVA_MINI_HOLD.png>) | 8 x 64x64 | 100 ms/frame, loop | source approved exported review required |
| `burst_and_fade` | [RENDERED_FROSTMAGE_STAFF_FROSTNOVA_BURST_AND_FADE.png](<Skills/Frost Nova/Burst and Fade/RENDERED_FROSTMAGE_STAFF_FROSTNOVA_BURST_AND_FADE.png>) | 12 x 64x64 | 100 ms/frame, once | source approved exported review required |

### Ice Lance

Formation -> charge hold -> independent long ice-spear flight -> one-shot impact. Charging and launch behavior follow the skill-specific rules; do not impose Icicle's timing. Delayed freeze uses the actual status decision and shared visual.

Design: [Ice Lance Skill.md](<Skills/Ice Lance/Ice Lance Skill.md>).

Artwork registry: [frost_mage_staff_icelance_animations.json](<Skills/Ice Lance/frost_mage_staff_icelance_animations.json>).

| Component | Native sheet | Frame grid | Decoded GIF preview | Recorded status |
| --- | --- | --- | --- | --- |
| `mini_formation` | [RENDERED_FROSTMAGE_STAFF_ICELANCE_MINI_FORMATION.png](<Skills/Ice Lance/Mini Formation/RENDERED_FROSTMAGE_STAFF_ICELANCE_MINI_FORMATION.png>) | 8 x 64x64 | 100 ms/frame, once | source approved exported review required |
| `charge_hold` | [RENDERED_FROSTMAGE_STAFF_ICELANCE_CHARGE_HOLD.png](<Skills/Ice Lance/Charge Hold/RENDERED_FROSTMAGE_STAFF_ICELANCE_CHARGE_HOLD.png>) | 8 x 64x64 | 100 ms/frame, loop | source approved exported review required |
| `flight` | [RENDERED_FROSTMAGE_STAFF_ICELANCE_FLIGHT.png](<Skills/Ice Lance/Flight/RENDERED_FROSTMAGE_STAFF_ICELANCE_FLIGHT.png>) | 8 x 64x64 | 100 ms/frame, loop | source approved exported review required |
| `impact` | [RENDERED_FROSTMAGE_STAFF_ICELANCE_IMPACT.png](<Skills/Ice Lance/Impact/RENDERED_FROSTMAGE_STAFF_ICELANCE_IMPACT.png>) | 8 x 64x64 | 100 ms/frame, once | source approved exported review required |

### Blizzard

Miniature formation/hold precedes a world-anchored cloud creation/loop/disappearance at the selected area. Repeatedly spawn independent falling-ice instances, choosing among four variants and their matching impacts; game moves each shard and may vary per-instance brightness. Stop new births and gameplay deliveries at storm expiry; existing visual-only shards can finish. Spawn density, timing, terrain and area remain open.

Design: [Blizzard Skill.md](<Skills/Blizzard/Blizzard Skill.md>).

Artwork registry: [frost_mage_staff_blizzard_animations.json](<Skills/Blizzard/frost_mage_staff_blizzard_animations.json>).

| Component | Native sheet | Frame grid | Decoded GIF preview | Recorded status |
| --- | --- | --- | --- | --- |
| `mini_formation` | [Frost Mage runtime manifest](../../frost-mage-phase2-manifest.json) | 12 x 64x64 | 800 ms, once | approved V3 |
| `mini_hold` | [RENDERED_FROSTMAGE_STAFF_BLIZZARD_MINI_HOLD.png](<Skills/Blizzard/Mini Hold/RENDERED_FROSTMAGE_STAFF_BLIZZARD_MINI_HOLD.png>) | 8 x 64x64 | 100 ms/frame, loop | source approved exported review required |
| `cloud_creation` | [RENDERED_FROSTMAGE_STAFF_BLIZZARD_CLOUD_CREATION.png](<Skills/Blizzard/Cloud Creation/RENDERED_FROSTMAGE_STAFF_BLIZZARD_CLOUD_CREATION.png>) | 8 x 64x64 | 100 ms/frame, once | source approved exported review required |
| `cloud_loop` | [RENDERED_FROSTMAGE_STAFF_BLIZZARD_CLOUD_LOOP.png](<Skills/Blizzard/Cloud Loop/RENDERED_FROSTMAGE_STAFF_BLIZZARD_CLOUD_LOOP.png>) | 8 x 64x64 | 100 ms/frame, loop | source approved exported review required |
| `cloud_disappearance` | [RENDERED_FROSTMAGE_STAFF_BLIZZARD_CLOUD_DISAPPEARANCE.png](<Skills/Blizzard/Cloud Disappearance/RENDERED_FROSTMAGE_STAFF_BLIZZARD_CLOUD_DISAPPEARANCE.png>) | 8 x 64x64 | 100 ms/frame, once | source approved exported review required |
| `falling_ice_variants` | [RENDERED_FROSTMAGE_STAFF_BLIZZARD_FALLING_ICE_VARIANT_1.png](<Skills/Blizzard/Falling Ice/RENDERED_FROSTMAGE_STAFF_BLIZZARD_FALLING_ICE_VARIANT_1.png>) | 4 x 64x64 | 100 ms/frame, loop | source approved exported review required |
| `falling_ice_variants` | [RENDERED_FROSTMAGE_STAFF_BLIZZARD_FALLING_ICE_VARIANT_2.png](<Skills/Blizzard/Falling Ice/RENDERED_FROSTMAGE_STAFF_BLIZZARD_FALLING_ICE_VARIANT_2.png>) | 4 x 64x64 | 100 ms/frame, loop | source approved exported review required |
| `falling_ice_variants` | [RENDERED_FROSTMAGE_STAFF_BLIZZARD_FALLING_ICE_VARIANT_3.png](<Skills/Blizzard/Falling Ice/RENDERED_FROSTMAGE_STAFF_BLIZZARD_FALLING_ICE_VARIANT_3.png>) | 4 x 64x64 | 100 ms/frame, loop | source approved exported review required |
| `falling_ice_variants` | [RENDERED_FROSTMAGE_STAFF_BLIZZARD_FALLING_ICE_VARIANT_4.png](<Skills/Blizzard/Falling Ice/RENDERED_FROSTMAGE_STAFF_BLIZZARD_FALLING_ICE_VARIANT_4.png>) | 4 x 64x64 | 100 ms/frame, loop | source approved exported review required |
| `ice_impact_variants` | [RENDERED_FROSTMAGE_STAFF_BLIZZARD_ICE_IMPACT_VARIANT_1.png](<Skills/Blizzard/Ice Impact/RENDERED_FROSTMAGE_STAFF_BLIZZARD_ICE_IMPACT_VARIANT_1.png>) | 8 x 64x64 | 100 ms/frame, once | source approved exported review required |
| `ice_impact_variants` | [RENDERED_FROSTMAGE_STAFF_BLIZZARD_ICE_IMPACT_VARIANT_2.png](<Skills/Blizzard/Ice Impact/RENDERED_FROSTMAGE_STAFF_BLIZZARD_ICE_IMPACT_VARIANT_2.png>) | 8 x 64x64 | 100 ms/frame, once | source approved exported review required |
| `ice_impact_variants` | [RENDERED_FROSTMAGE_STAFF_BLIZZARD_ICE_IMPACT_VARIANT_3.png](<Skills/Blizzard/Ice Impact/RENDERED_FROSTMAGE_STAFF_BLIZZARD_ICE_IMPACT_VARIANT_3.png>) | 8 x 64x64 | 100 ms/frame, once | source approved exported review required |
| `ice_impact_variants` | [RENDERED_FROSTMAGE_STAFF_BLIZZARD_ICE_IMPACT_VARIANT_4.png](<Skills/Blizzard/Ice Impact/RENDERED_FROSTMAGE_STAFF_BLIZZARD_ICE_IMPACT_VARIANT_4.png>) | 8 x 64x64 | 100 ms/frame, once | source approved exported review required |

### Chilling

Use the approved 10-frame small-sparkle status loop on a recipient while the actual slow/chill is present. It has no independent gameplay effect.

Artwork registry: [frost_mage_staff_chilling_animations.json](<Skills/Chilling/frost_mage_staff_chilling_animations.json>).

| Component | Native sheet | Frame grid | Decoded GIF preview | Recorded status |
| --- | --- | --- | --- | --- |
| `chilling_loop` | [RENDERED_FROSTMAGE_STAFF_CHILLING_LOOP.png](<Skills/Chilling/RENDERED_FROSTMAGE_STAFF_CHILLING_LOOP.png>) | 10 x 64x64 | 100 ms/frame, loop | source approved exported review required |

### Frozen

Apply the approved 8-frame spikes appearance once at the recipient's feet when Frozen is actually applied, then retain an appropriate visible frozen state while active; play the approved 8-frame crumble on removal. The held state/anchor and airborne behavior need implementation review.

Artwork registry: [frost_mage_staff_frozen_animations.json](<Skills/Frozen/frost_mage_staff_frozen_animations.json>).

| Component | Native sheet | Frame grid | Decoded GIF preview | Recorded status |
| --- | --- | --- | --- | --- |
| `appearance` | [RENDERED_FROSTMAGE_STAFF_FROZEN_APPEARANCE.png](<Skills/Frozen/Appearance/RENDERED_FROSTMAGE_STAFF_FROZEN_APPEARANCE.png>) | 8 x 64x64 | 100 ms/frame, once | source approved exported review required |
| `crumble` | [RENDERED_FROSTMAGE_STAFF_FROZEN_CRUMBLE.png](<Skills/Frozen/Crumble/RENDERED_FROSTMAGE_STAFF_FROZEN_CRUMBLE.png>) | 8 x 64x64 | 100 ms/frame, once | source approved exported review required |

### Winter's Chill

Successful tier skill delivery readies Winter's Chill when it is off cooldown. An eligible weapon-skill hit consumes readiness, applies Frozen, and starts the cooldown. Carry the originating slot through delayed impacts so this rule works across loadouts. Use the separately documented slow/frozen status visuals only when the corresponding status is actually applied.

No dedicated skill folder/registry was found in this workspace snapshot; use the class skill overview and decide whether a separate visual is needed.

## Sound candidates (15 November 2026)

These existing WAVs are **proposed filename-based mappings** unless the user has explicitly confirmed a use below. Audio has not been auditioned or runtime-tested. The links are workspace paths, not Godot `res://` paths. See the [shared audio handoff](<../Godot Sprite Integration Guide.md#character-sound-handoff-15-november-2026>) for event ownership and review.

| Event or use | Existing sound candidate |
| --- | --- |
| Footsteps | [frost.wav](<../../sounds/Characters/Actions/Footsteps/frost.wav>) |
| Jump | [Jump.wav](<../../sounds/Characters/Actions/Jump.wav>) |
| Landing | [Fall Impact.wav](<../../sounds/Characters/Actions/Fall Impact.wav>) |
| Dash | [Dash.wav](<../../sounds/Characters/Actions/Dash.wav>) |
| Down | [Frost Mage.wav](<../../sounds/Characters/Actions/Down/Frost Mage.wav>) |
| Revival | [Frost Mage.wav](<../../sounds/Characters/Actions/Revive/Frost Mage.wav>) |
| Spell formation, where applicable | [Frost Mage.wav](<../../sounds/Characters/Spells/Formation/Frost Mage.wav>) |
| Spell release, where applicable | [Frost Mage.wav](<../../sounds/Characters/Spells/Release/Frost Mage.wav>) |
| Basic staff strike | [Staff Smack.wav](<../../sounds/Characters/Weapon Basic Melee Attack/Staff Smack.wav>) |
| Basic staff hit | [Staff Hit.wav](<../../sounds/Characters/Weapon Basic Melee Impact/Staff Hit.wav>) |
| Icicle | [Icicle.wav](<../../sounds/Characters/Spells/Impact/Icicle.wav>) |
| Frost Nova | [Frost Nova.wav](<../../sounds/Characters/Spells/Impact/Frost Nova.wav>) |
| Ice Lance | [Ice Lance.wav](<../../sounds/Characters/Spells/Impact/Ice Lance.wav>) |
| Blizzard cloud | [Blizzard Cloud.wav](<../../sounds/Characters/Spells/Impact/Blizzard Cloud.wav>) |
| Falling ice | [Falling Ice.wav](<../../sounds/Characters/Spells/Impact/Falling Ice.wav>) |

Chilling, Frozen and Winter’s Chill intentionally have no sound cues, as confirmed by the user. The Blizzard cloud file is about 22.93 seconds; the user deferred adjustment of its duration and fit to implementation.

Current WAV files are preferred; the archived matches under `sounds/old` are not separate selected cues. Exact timing, audio mix, loop behavior, overlap, asset import and runtime playback remain unverified.

## Integration checks and unresolved decisions

- Resolve the actual Godot project, copy/import paths, animation resource setup and engine version before writing `res://` references. These workspace paths are not engine paths.
- Read the linked current skill and character source before implementation. Preview timing is not a substitute for input, movement, damage, healing, status or cooldown decisions.
- Verify attachments, selected facing, native-scale legibility, animation seams, state transitions, pause/interruption, cleanup and multiple concurrent instances. Record any tests actually performed; this document does not establish Godot or live-playback validation.
- Cosmetic particles and sprites never create extra gameplay deliveries. Preserve approved assets, flag missing/review-required art, and use any multiplayer authority rules selected for the actual project.

## Locomotion loop continuity (14 November 2026)

Frame 1 and the final frame must show distinct phases of the same movement cycle. In a zero-indexed eight-frame clip, frame 7 should lead into frame 0 at the same cadence as the other transitions. Use a distinct motion phase in every frame. Small color or detail changes alone do not make a repeated pose distinct. Track each leg through contact, support, lift and swing across the seam. For creatures with more than two legs, track the leg groups. For hovering creatures, continue the hover motion across the seam. Check the source and exported frames, then watch several repetitions at the intended playback speed. Apply this rule to new and revised locomotion loops. Use it when reviewing existing exports and record any failed checks before planning replacements.


The 14 November approved walk replacement is review-required. Its gait, eye detail, color and visible scale against idle need playback and native-scale checks.


The user approved `FROSTMAGE_STAFF_MOVE_V4` on 15 November 2026. Its [export](<Move/FROSTMAGE_STAFF_MOVE_V4 Export.md>) is review-required. Bounds vary with the crest and movement; inspect attachment and support contacts against idle. The previously listed move remains in place until the new export passes review; its own review status still applies.
