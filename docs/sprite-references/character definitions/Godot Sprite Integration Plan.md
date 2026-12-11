# Godot sprite integration documentation plan

Planning draft, 13 November 2026. This document proposes how to give a future Godot implementation enough information to find and use approved character and skill artwork. It is not a Godot scene, a gameplay implementation, or an approval of unreviewed assets.

## Goal and scope

For any selected class, weapon, skill or status, an assistant working in Godot should be able to discover the appropriate source documents, identify the intended native sprite sheets, and understand how their animations connect without asking the user to identify every file. Cover character body actions, weapon skills, tier skills, passives, projectiles and shared statuses. Keep the approved character and effect artwork separate where the existing designs require it.

**Important distinction:** Markdown guides a person or an assistant; Godot does not execute it automatically. For reusable runtime loading, a Godot project must explicitly create resources or implement a loader for structured metadata. The existing JSON registries describe art and QA; no current evidence establishes them as a runtime API.

## Proposed document structure

1. **One shared integration guide:** define terminology, source precedence, import and pixel-rendering conventions, common lifecycle rules, attachment concepts and verification. Link this guide from the Godot project's applicable instructions when that project is available.
2. **One discoverable class index per loadout:** link its character animation registry and each selected weapon skill, tier skill, passive and relevant shared effect. Prefer extending existing class overviews rather than duplicating their mechanics.
3. **A Godot integration section in each existing skill document:** list exact current sheet paths and phase behavior using the template below. Reuse the existing skill Markdown and its neighboring animation registry; do not create a second conflicting per-skill document merely for Godot. A separate integration document is warranted only when a skill's size makes its current file hard to use.
4. **Existing JSON registries remain the frame and asset inventory.** Check them against actual files and the skill's current decisions. If a machine-readable contract becomes useful, design one explicitly after inspecting the actual Godot project; do not assume every existing registry has identical keys or already drives the game.

For a Godot task, the future assistant should read the project's own `AGENTS.md`, the shared integration guide, the loadout index, the selected skill and its registry, then verify paths and review status. It must identify the actual Godot project and import location before writing `res://` paths. A document outside the Godot workspace must be linked or made available to that session; do not assume an assistant sees another workspace or an external disk folder automatically.

## Monster handoff

Monster body animations, effects and sound routing use their own [monster integration guide](<../monster definitions/Monster Godot Integration Guide.md>) and [forest-monster handoff](<../monster definitions/stage 1/monsters/Forest Monsters Godot Integration.md>). The forest handoff maps the ten regular monsters' selected WAV files, records the user's idle and attack-impact decisions, and separates confirmed gameplay events from audiovisual cues. Leshen and the stage boss have separate designs and are not part of that regular-monster sound mapping. These documents are not an implemented Godot loader or proof of runtime testing.

## Per-skill integration section

Every section should identify the class/loadout, skill, source links, approval and export status, and whether the implementation is planned or tested. Give each visual a stable role and list:

| Field | Required information |
| --- | --- |
| Asset | Exact existing native `RENDERED` PNG path relative to the skill document, file existence, selected version and review status. Use source images for art review; GIFs are previews. Record the actual `res://` path only after import and verification. |
| Frames | Cell dimensions, columns/rows, frame order and count; loop/one-shot and recorded preview timing. Mark gameplay timing separately. Default 64 × 64 is not proof that every existing asset uses that size. |
| Placement | The local visual anchor and whether it is measured or approximate, where it attaches, layering, orientation, mirroring and scale. Describe relative to the character, target, projectile or world location. Unknown offsets stay explicitly unmeasured. |
| Lifetime | Entry trigger, transition, hold conditions, release, collision/impact, expiration, cancellation, interruption and cleanup. Distinguish loops from one-shots and distinguish a visual marker from an authoritative gameplay event. |
| Composition | Reused body animation, independent VFX, projectiles, spawned particles and shared status effects; specify who owns each and whether it follows an entity or stays in the world. |
| Verification | Source approval, native/GIF QA, transition and 1× readability, actual attachment, angle, timing and Godot runtime status. Record unresolved mismatches rather than inventing a fix or silently selecting another version. |
| Multiplication | Whether an image is one particle, a cluster containing several particles, a projectile or a reusable tile; document instance creation, variant selection, spatial distribution, timing, maximum instances, cleanup and any randomness. Unknown values remain tuning proposals. |

Use the PNG sheet for Godot unless a project-specific implementation chooses otherwise; the GIF is a review preview and can have a background or quantized colors. Godot's `SpriteFrames` and `AnimatedSprite2D` are one suitable option for ordinary 2D frame animations, but inspect the actual Godot version and project structure before selecting nodes, APIs or resource paths. See [Godot's 2D sprite animation documentation](https://docs.godotengine.org/en/stable/tutorials/2d/2d_sprite_animation.html). Do not assume every effect is one animation: Blizzard's cloud and independently spawned shards, target-attached statuses, tiled beams and body-attached effects have different composition and lifetime needs.

## Coverage: all classes and ordinary actions

The eventual index should cover the eight initial loadouts in [the skill list](<../listskill.md>). A listed skill is a documentation responsibility, not proof that its art exists, is approved or is ready for Godot. Resolve actual paths and status from the current class and skill registries instead of guessing from a filename.

| Class | Basic / weapon skill | Tier I–III | Passive and shared visual concerns |
| --- | --- | --- | --- |
| Warrior | Axe attacks; separate weapon skill remains a proposal. | Throw Weapon, Wild Charge, Berserker. | Killing Spree; embedded weapon, movement and buff visuals where selected. |
| Rogue | Dual-dagger throws; Swipe. | Shock Powder, Shadowstep, Mutilate. | Coated Blades; poisoned-target skulls and the shared stun. |
| Archer | Bow draw, three aim holds, release, arrow and grounded kick; no separate castable bow weapon skill. | Power Shot, Barrage, Rain of Arrows. | Rhythm; ordinary and embedded arrows, repeated shots and body overlays. |
| Paladin | Mace attacks and Guard. | Purge Heal, Divine Oath, Battle Banner. | Vanguard; shared stun, attached banner and world-space area particles. |
| Priest | Staff attacks and Radiant Burst. | Penance, Circle of Healing, Barrier. | Healing Focus; target effects and shared absorption visuals where actually selected. |
| Fire Mage | Staff attacks and Fireball. | Fire Breath, Meteor, Wall of Flames. | Scorching Flames and applicable burning feedback. |
| Frost Mage | Staff attacks and Icicle. | Frost Nova, Ice Lance, Blizzard. | Winter’s Chill and the separately documented chilling/frozen visuals. |
| Arcane Mage | Staff attacks and Arcane Blast. | Arcane Missiles, Arcane Beam, Burst Blink. | Fissile Magic and its secondary explosion. |

For **each class's character body**, provide an action map from the class's own current animation registry and preset. Cover the actions that actually exist or are explicitly planned: idle, walking and facing, jump/fall/landing as appropriate, crouch/stand, dash, basic and directional/moving/airborne attack variants, plus aim, cast or guard phases where relevant. Mark missing actions and unverified replacements; do not invent a landing, hurt, death or directional sheet simply to fill a template.

For every body action record the exact sheet and version, cells, count, timing, loop/hold/one-shot, facing, intended anchor and transitions. Describe state priority and interruption only from that loadout's decisions. Physics/gameplay owns world displacement, ground contact, gravity and collision; a locally animated walk or dash must not unintentionally translate the whole character a second time. Preserve attack phase when switching between variants where the class rules require it, and avoid adding a second attack or projectile from a visual transition. For Guard, preserve selected facing during backward movement and permit walking only when fully raised. Compare idle/move/airborne and action entry/exit at actual scale; record untested transitions.

## Repeated sprites, particles and composition

An integration section should first identify **the unit being spawned**. A sheet may depict one animated particle, a cluster of many particles already baked into one animation, one projectile, a stationary beam segment or an entire effect. Repeating a cluster creates more clusters, not a way to address or individually control its baked-in dots. Use separate game-side instances when particles need independent world positions or lifetimes; do not split, repaint or rerender approved artwork silently.

For each repeated component document:

1. **Source and variants:** exact native sheet for each usable variant, frame count and playback, selected versus superseded or review-required assets, and any one-to-one pair such as shard variant to matching impact. The default one-shot/loop setting comes from its own registry, not from another effect.
2. **Birth:** the event and owner that permit emission; whether it starts immediately or at a later selected event; a recommended spawn-region shape anchored to the relevant character, world point or target. Keep rate, distribution, maximum simultaneous instances and density as explicitly provisional until selected and tested. Name randomization rules and whether variation is cosmetic, but do not claim a specific seed or network implementation has been chosen.
3. **Motion and coordinates:** distinguish the emitter's movement from each spawned instance's motion. Specify local-follow, target-follow or world-space after birth, the intended direction, velocity and any gravity, and what movement is already baked into its frames. Avoid applying the same upward/falling motion a second time unless deliberately designed. Spawn region and visual reach do not define a hitbox.
4. **Lifetime:** duration and whether the sprite loops or plays once; how an existing particle behaves when its emitter moves, the skill ends, the owner despawns or the game pauses. Stop new emissions at the authoritative end; let already spawned visual-only instances finish where appropriate, subject to an explicit cleanup policy. Clamp instance counts and prevent leaked or infinite emitters; reuse/pooling is optional if profiling shows it is useful.
5. **Gameplay and multiplayer:** state whether an instance is purely cosmetic or represents an authoritative gameplay projectile. Visual copies and their completion signals must never add damage, healing, status applications or collisions. When networked behavior is designed, specify which events/positions are authoritative, how observers start and stop visuals, and whether a late observer needs the current active state; do not require identical cosmetic random patterns unless gameplay or an explicit decision requires it.
6. **Composition and testing:** specify relative layer, allowed mirroring/rotation, pixel filtering, approximate size, occupancy and overlap; compare on light/dark backgrounds and at native scale. Test stationary, moving, reversing, ending, interruption and owner removal, as appropriate, along with all variants and visual-to-gameplay boundaries. No test is passed merely because the document names it.

### Worked example: Paladin Battle Banner

The existing [Battle Banner plan](<Paladin/Skills/Battle Banner/Battle Banner Skill.md>) and [registry](<Paladin/Skills/Battle Banner/paladin_maceshield_battlebanner_animations.json>) define the inputs. As a recommended composition:

- On the grounded mace-raise activation, reuse the approved Paladin body action if its actual transitions fit. The separate banner appears, then its waving loop remains attached behind Paladin; its measured back offset, mirroring and per-pose layering are still unverified. The banner follows him; its cloth animates independently of the body.
- During the active effect, a visual emitter chooses positions around Paladin's **current** location and instantiates one of four approved [area-particle cluster sheets](<Paladin/Skills/Battle Banner/Area Particles/>). Each animation contains roughly eight tiny white/silver dots that rise, twinkle and fade. Each cluster uses eight frames, one-shot, with a recorded **150 ms per frame preview**. Do not treat 150 ms, the number of dots, the 64 × 64 cell, or the visual area as a final emission rate, lifetime tuning, radius or healing tick.
- The spawn origin follows Paladin for **new** clusters. Once created, each cluster remains at its own world position as its baked dots rise and disappear; it does not follow Paladin or the banner. Select among the four variants and stagger spawn locations/times; exact rate, area, variant weighting and instance cap remain tunable proposals.
- On expiry or interruption, stop spawning, play the separate banner disappearance and let existing clusters finish their one-shot fade without continuing gameplay effects. A detached visual can outlive its parent only for its finite visual lifetime; owner deletion and scene changes need explicit cleanup. A separate authoritative system decides buff/heal eligibility and cadence.
- The approved waving sheet has recorded pole registration drift and variants 2 and 4 have possible particle discontinuities. Review all transitions, spawn layering, motion and Godot playback before treating the composition as ready. The plan does not authorize silently correcting approved pixels.

The following native sheets exist and are all **review-required**. Each has eight 64 × 64 cells in a 512 × 64 row; the listed durations are existing GIF preview timing. Exact project import paths and gameplay timing are not yet established.

| Component | Native sheet | Playback / preview frame duration |
| --- | --- | --- |
| Banner appearance | [Appearance](<Paladin/Skills/Battle Banner/Appearance/RENDERED_PALADIN_MACESHIELD_BATTLEBANNER_APPEARANCE.png>) | Once / 100 ms |
| Banner waving | [Waving](<Paladin/Skills/Battle Banner/Waving/RENDERED_PALADIN_MACESHIELD_BATTLEBANNER_WAVING.png>) | Loop / 100 ms |
| Banner disappearance | [Disappearance](<Paladin/Skills/Battle Banner/Disappearance/RENDERED_PALADIN_MACESHIELD_BATTLEBANNER_DISAPPEARANCE.png>) | Once / 100 ms |
| Particle cluster 1 | [Variant 1](<Paladin/Skills/Battle Banner/Area Particles/Variant 1/RENDERED_PALADIN_MACESHIELD_BATTLEBANNER_AREA_PARTICLES_VARIANT_1.png>) | Once / 150 ms |
| Particle cluster 2 | [Variant 2](<Paladin/Skills/Battle Banner/Area Particles/Variant 2/RENDERED_PALADIN_MACESHIELD_BATTLEBANNER_AREA_PARTICLES_VARIANT_2.png>) | Once / 150 ms |
| Particle cluster 3 | [Variant 3](<Paladin/Skills/Battle Banner/Area Particles/Variant 3/RENDERED_PALADIN_MACESHIELD_BATTLEBANNER_AREA_PARTICLES_VARIANT_3.png>) | Once / 150 ms |
| Particle cluster 4 | [Variant 4](<Paladin/Skills/Battle Banner/Area Particles/Variant 4/RENDERED_PALADIN_MACESHIELD_BATTLEBANNER_AREA_PARTICLES_VARIANT_4.png>) | Once / 150 ms |

### Worked example: Frost Mage Blizzard

After miniature formation and hold, release creates a storm at the selected world location. A separate cloud uses creation, loop and disappearance sheets. A storm controller can repeatedly spawn independently moving falling-ice instances at staggered positions; choose from the four approved shapes and use the matching impact variation at the visual endpoint. Use per-instance visual brightness for depth, consistently through flight and impact, as the [Blizzard plan](<Frost Mage/Skills/Blizzard/Blizzard Skill.md>) describes. At storm end, stop new shards and gameplay deliveries, play cloud disappearance, and let existing visual-only shards finish or fade without late damage. Actual range, spawn rate, terrain interactions, lifetime and gameplay timing are not established by these images.

Other reusable patterns include recipient-following Rogue poison skulls, repeated Penance bolts, Archer's independently spawned arrows, and Arcane Beam's potentially repeated body section. Record the actual asset and ownership for each rather than force every skill into Fireball's four-stage sequence.

## Worked example: Fire Mage Fireball

This is an example of the proposed documentation, using the current [Fireball skill plan](<Fire Mage/Skills/Fireball/Fireball Skill.md>) and [effect registry](<Fire Mage/Skills/Fireball/fire_mage_staff_fireball_animations.json>). These are workspace paths, not `res://` paths. On 13 November 2026, each listed PNG exists and is 512 × 64: eight 64 × 64 cells in a horizontal row. All four sources are approved and exported with playback review required; 80 ms per frame is recorded preview timing, not finalized cast, travel or impact timing.

| Phase | Existing native sheet | Loop | Purpose and location |
| --- | --- | --- | --- |
| Formation | [Formation PNG](<Fire Mage/Skills/Fireball/Formation/RENDERED_FIREMAGE_STAFF_FIREBALL_FORMATION.png>) | No | Form once near the measured casting emitter while the player holds and aims. |
| Hold | [Hold PNG](<Fire Mage/Skills/Fireball/Hold/RENDERED_FIREMAGE_STAFF_FIREBALL_HOLD.png>) | Yes | After formation completes, remain attached near the casting emitter until release or cancellation. |
| Flight | [Flight V2 PNG](<Fire Mage/Skills/Fireball/Flight/RENDERED_FIREMAGE_STAFF_FIREBALL_FLIGHT_V2.png>) | Yes | On valid release, spawn one projectile; game movement carries it in the selected direction. The registry records V2 as active, but it is larger than the user's later small-fireball direction. |
| Impact | [Impact PNG](<Fire Mage/Skills/Fireball/Impact/RENDERED_FIREMAGE_STAFF_FIREBALL_IMPACT.png>) | No | At a valid collision, stop flight and show the one-shot explosion at the collision point, then remove the visual. |

The approved smaller [flight V3](<Fire Mage/Skills/Fireball/Flight/RENDERED_FIREMAGE_STAFF_FIREBALL_FLIGHT_V3.png>) exists but is recorded as non-active because its ember motion failed review. Do not silently choose it, claim V2 meets the newer small-head direction, or delete either version. Resolve the intended production flight through review.

Sequence: begin `formation` on a valid hold; if released before formation completes, cancel without firing; otherwise enter `hold` while the input remains held. A valid release after formation ends the attached charge and creates one `flight`. A qualifying collision ends flight and starts `impact` once. An interrupted or canceled preparation does not create a shot. Character casting poses are separate and do not add another projectile or damage event. Later gameplay implementation must define exact projectile collision, timeout, damage and interruptions from the authoritative skill rules rather than infer them from the animation.

The registry lists tentative local effect pivots `(32,32)` for formation, `(32,33)` for hold, `(40,32)` for flight V2 and `(33,32)` for impact. These are not verified staff-tip or collision offsets. Measure the actual casting attachment and compare phase endpoints in the game; runtime position, aiming, mirroring, projectile behavior and transitions have not been tested.

## Proposed rollout

1. Agree on the shared guide and per-skill section format. Keep existing behavior and visual design documents authoritative for their own domains.
2. Write and validate Fireball's actual integration section against its native files, registry and this example. Resolve its flight selection and attachment only when the user and testing establish them.
3. Apply the format to one contrasting skill with multiple independent components or character actions, such as Blizzard or Paladin Guard, before extending it to all selected class skills and reusable status effects.
4. When the Godot project is available, link the guide from its instructions, decide an import structure, populate verified `res://` paths and build only the requested scenes/resources. Recheck actual project and engine version first.
5. Verify per skill: file and version selection, frames and loop, meaningful entry/exit, interruption and cleanup, layering, attachments and native-scale playback. Test runtime behavior and gameplay authority only when those systems exist; record what was not tested.

## Decisions still open

- Where the Godot project will live and where imported assets will be stored. No project or connected editor was found in this workspace on 13 November 2026.
- Whether the eventual game should use hand-authored Godot resources or an explicitly implemented structured-data loader; Markdown alone cannot make this choice automatic.
- The production Fireball flight version, emitter offsets, visual pivots after composition, gameplay timings and any per-skill unresolved behavior. Review-required assets are not production-ready by implication.
