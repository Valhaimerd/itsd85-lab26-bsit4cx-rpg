# Leshen visual design

> **Leshen reset notice (21 November 2026):** This is a historical project copy. All prior Leshen body sheets, idle and portrait were deleted; claims below that they remain available or approved are superseded. Standalone effects and sounds remain. Read the authoritative resources workspace `monster definitions/Stage 1 Boss/Leshen/Leshen Godot Integration.md` for current status. Other monsters are unaffected.

Working plan, 14 November 2026. The Leshen is the Stage 1 elite, separate from the regular monsters and the Elderwood Sovereign. The user selected a **skull face with a moss cloak**, a downward claw swipe, a straight-flying thorny branch and ground cracks before the root burst. The idle, latest walk and charge, jump, three attacks, airborne scream and dramatic death sources are approved; their exports remain review-required. The user requested a new three-part scream sequence.

## Research and reference roles

The leshy is a forest spirit in Slavic folklore, associated with the forest and its animals. Accounts describe a shape-shifter that can be feared as well as protective; see [PBS Monstrum: Leshy](https://www.pbs.org/video/leshy-the-slavic-lord-of-the-forest-ni1mmk/). The deer-skull-and-antler monster familiar from games is a modern fantasy interpretation, not a universal traditional depiction; see [The Invention of Leshy](https://journals.sagepub.com/doi/full/10.1177/15554120251397689).

The user's two supplied images establish visual preferences: an antlered animal-skull face, wooden limbs and woodland growth. Their exact designs are references for discussion, not existing project art or approved pixels. Other visual references include [Stephanie Law's Leshy](https://www.shadowscapes.com/image.php?bid=1477&lineid=6), an artist's woodland-spirit interpretation, and this [moss-and-branch Leshy concept](https://www.beastandmyth.com/monsters-and-myths/leshy-forest-spirit). Use these to discuss broad features, not to copy a particular composition. Choose an original silhouette compatible with the project's pixel art.

## Proposed appearance

- **Silhouette:** a tall, hunched woodland guardian, longer-limbed and more upright than the squat Moss Monster and more irregular and unsettling than the Treant. This is a large creature; size beside the player and other large monsters must be assessed from actual art.
- **Head:** an animal-skull-like face beneath a branching crown. Keep the skull and antlers readable within the 192 x 248 cell, with transparent margins and no cropped tips. The user liked the single-image design and wants the long slender arms to extend visibly during actions; leave enough room for them without changing the body scale. The exact skull shape, eye appearance, antler width and identity details remain to be selected.
- **Body:** twisted bark and roots with visible long branch arms and claw-like wooden fingers. A ragged moss cloak drapes over the shoulders and back, with a few strands or small fungal accents; leave the attacking arms and body silhouette readable. Avoid copying specific ornaments, costume, skull arrangement or proportions from either reference.
- **Palette proposal:** dark bark browns, muted woodland greens and a pale weathered skull, with restrained highlights and a limited number of large pixel clusters. Final colors and lighting come from the approved idle; no exact palette is approved.
- **View and scale:** side-facing, compatible with the existing forest monsters. Use the user-approved **192 x 248 native pixels per body frame** (width x height), with 192-pixel horizontal and 248-pixel vertical stride and no cell gaps; detached effects use the applicable **64 x 64** default. The user wants Leshen to read as tall. The approved idle export measures approximately 142 pixels high in frame 0 at alpha >=128; assess its apparent scale beside the player and larger monsters. Bounds do not establish anatomical pivots. These are cells, not visual dimensions or combat range. Keep all poses at a consistent scale and anchor, compare against the 46-pixel Fire Mage idle and existing large monsters, and test mirroring. Allow for the existing approved large-monster appearance rather than applying small-humanoid doll proportions mechanically.

## Action revision: idle lighting and visible eyes

The approved idle source and native sheet are the primary references for Leshen's appearance, body scale, dark olive moss, brown bark, weathered skull and lighting. Keep illumination and material colors consistent through each new action; do not brighten the whole creature or change its exposure during the motion. Existing approved assets remain intact until replacement sources are approved and checked.

The user requests a readable eye in every revised action, including walk and charge. Show the existing near-side eye as a tiny, clearly contrasting golden point in the dark skull socket whenever the face is visible, including attack and recovery poses. Preserve the profile and skull anatomy; do not add human eyes or an extra eye to the side view. Evaluate visibility at native scale after approval. Walk, charge and jump need replacement source reviews in addition to the three attacks, scream and death. References and prompts do not guarantee identical colors or prove native-scale visibility.

For the branch throw, track precisely two shoulder-to-hand arm paths in each frame. The throwing arm moves out of its idle position to grip and release the branch; the second arm can be partially hidden behind the cloak. Do not retain an idle duplicate or draw a third arm. The branch becomes a separate projectile at release.

## Idle-based correction brief

On 15 November 2026 the user requested corrections after the consistency review. Use the original approved `Leshen/Idle/GENERATE_LESHEN_IDLE.png` and `Leshen/Idle/RENDERED_LESHEN_IDLE.png` as identity, color, lighting and scale references. The source SHA-256 is `d79625663b827239168d8f6018aaf38021df769c2494bd9a9a480094d413120e`. The following are individual observed source frame-0 pixels, not an exhaustive palette or recolor table. Coordinates are source-image pixels from its top-left, and alpha values are preserved in the reference.

| Reference region | Source coordinate | sRGB | Alpha |
| --- | --- | --- | ---: |
| Moss | (180,190) | `#9E9554` | 250 |
| Moss | (160,250) | `#A09859` | 253 |
| Wood | (180,240) | `#856759` | 253 |
| Wood | (200,380) | `#846456` | 252 |
| Skull | (240,190) | `#E1CCAD` | 252 |

Prioritize the airborne scream transitions and descent's oversized neutral endpoint, then the darker thorn throw and grounded scream. Check other actions against matching materials and anatomical landmarks before deciding whether each needs a new source. The 142-pixel idle alpha-bound height is a screening measurement, not a universal silhouette-size target. Keep the existing motion and approved identity, including two attached arms and the user's visible golden eye. For rise, loop and descent, compare airborne attachment and endpoint alignment together. New source previews require explicit generation and individual approval before export. See the [consistency review](<Leshen Consistency Review.md>) for measurements and limitations.

## Proposed body actions

**Locomotion loop revision (14 November 2026):** For new or revised walk and charge cycles, all frames must be distinct successive phases. Frame 8 leads naturally into frame 1; do not duplicate frame 1 at the end. Track each anatomical leg independently through contact, support, lift and swing so the legs alternate who leads, including across the seam. Preserve the fixed body scale, anchor, colors and visible eye. Review actual playback at speed; an image sheet or distinct pixel counts alone do not prove a smooth gait. Existing approved assets remain unchanged until separately revised and approved.

One body sheet for each action, with distinct readable anticipation and recovery. Frame counts are unapproved starting points, not a request to generate art.

| Action | Playback | Proposed motion |
| --- | --- | --- |
| Grand entrance | Once, then idle | Motionless woodland guardian awakens, lifts its head and unfolds its arms before settling into idle. See the entrance plan below. |
| Idle | Loop | A restrained heavy breath; cloak and branch tips settle with subtle movement. |
| Move | Loop | A deliberate, weighty walk with alternating long limbs; rooted feet make readable contact. |
| Charge / run | Loop while charging; transition based on gameplay | A distinct forceful run toward the target, with alternating strides, forward lean and trailing moss. Temporarily replaces the normal move animation during the occasional charge. |
| Jump | Once; hold the final airborne pose while needed | Bend root legs, push off, and tuck slightly as arms and cloak follow. See the [jump plan](<../monsters/Forest Monster Jump Action Plan.md>); return to idle or movement on landing. |
| Melee attack | Once | Dramatically draw back and lift one long claw, drive it downward toward the smaller character level, follow through and recover. |
| Ranged attack | Once | Exaggerated torso and shoulder wind-up, visibly ready and throw a thorny branch, then follow through and recover. The released projectile is separate. |
| Area attack | Once | A dramatic full-body wind-up and emphatic downward or outward gesture commands the ground; cracks warn of roots bursting around Leshen, then it recovers. Exact gesture remains open. |
| Airborne scream sequence | Two one-shots surrounding a sustained loop (planned) | Rise from idle into an open-armed scream; sustain the scream; descend and return to idle. See the three-sheet plan below. |
| Grounded death scream | Once | While both feet remain planted, brace, rear back and scream; settle into the starting pose for the separate death. |
| Dramatic death | Once | Begin after the grounded scream and collapse dramatically without another scream, ending in a clear inert pose. |

Charge is a separate occasional mobility action in addition to the normal walk, not a fourth attack; exact start, stop and any impact rules remain open. The throw's prop continuity and exact release pose must be decided when its action is planned for generation. Projectiles and roots are separate visual elements, and the body should remain at the same visual size and anchor across its actions. The exact motion, frame counts, pivots and timing need their own review.

## Grand entrance: The Forest Awakens

On 15 November 2026 the user selected this visual direction. The entrance is a separate one-shot that ends in the approved idle, not an attack or an airborne scream. The user wants the pending Leshen corrections generated and reviewed first, after the image-generation limit resets. This entrance is documented for later; its artwork has not been requested or approved.

1. Leshen stands motionless and hunched among roots and its moss cloak. Its full silhouette is visible from the beginning.
2. A tiny golden eye appears in the dark skull socket. The skull and antlers rise slowly.
3. The torso lifts and the two long wooden arms unfold with connected, coherent motion. A few leaves loosen from the cloak.
4. Leshen turns its attention toward the player, eases back into its familiar hunch and settles into its approved idle pose.

Aim for an eerie, deliberate performance, with a slow opening and a purposeful final movement. Approximately 3–4 seconds is a starting target; frame count, timing, holds, trigger and any sound remain undecided. Loose leaves are an optional separate effect, not baked into the body, so they do not conceal its movement. Their artwork needs its own explicit generation request and source approval.

Use the approved idle source and native sheet as the primary identity, scale, color, lighting and final-pose references. Preserve the right-facing skull, antlers, moss, brown wood, tiny golden near-side eye and two continuous arms. Use **192 x 248 native cells** with consistent pixel density and margins; the idle's approximately 142-pixel visible height is a reference measurement, not a reason to resize poses independently. Match the final entrance pose and grounded position to the idle's opening pose at a common scale and anchor. Review the source for anatomy, color, proportions and continuity; after source approval, check native readability, playback and the entrance-to-idle transition. Godot runtime behavior remains unverified until tested.

## Elite performance direction and action revisions

The user wants miniboss attacks to feel terrifying and monstrous through **exaggerated body movement**. Preserve the approved Leshen's tall silhouette, long limbs, colors, 192 x 248 cells and apparent scale. Show readable anticipation, a committed motion and follow-through in the torso, shoulders, arms, cloak and root legs; maintain attached anatomy and a recognizable warning. Gameplay owns world movement and the actual hit; do not bake travel into poses or crop long arms. Exact timing and intensity remain to be reviewed.

- **Downward claw swipe:** draw one long arm high and back, twist and lean the body, then sweep sharply downward in front toward the much shorter player. Follow through low and return to idle. Keep the limb attached and the silhouette readable; compare the attack against the 46-pixel Fire Mage to establish visual contact, without using art to set a hitbox. The earlier horizontal swipe preview is superseded as a proposal and was not approved.
- **Thorn throw:** rear back through the shoulders and torso, wind up the arm, drive it forward, release, then visibly recover. Keep the branch held continuously through wind-up and spawn the independent projectile only on the validated release event. Do not exaggerate by changing body scale or creating extra hands. The user identified an extra third arm in the earlier preview. Animate the existing screen-right hanging arm as the throwing arm: trace one continuous shoulder, upper arm, forearm and hand as it lifts, holds, throws and returns. The existing screen-left arm remains the other arm. Do not keep a second copy of the throwing arm hanging in its idle position. In every frame there are exactly two arms and at most two hands; occlusion may hide part of one arm. Inspect the selected arm from shoulder to hand in every pose, especially wind-up, release and recovery.
- **Root cast:** broaden the posture and visibly wind up the body before a powerful ground-command gesture; the ground cracks and roots remain separate effects. The separate scream action below is not automatically part of this cast.

## Airborne scream: three-sheet visual plan

The user requested three connected sheets, replacing the earlier single airborne scream concept, and requested generation on 14 November 2026. The user approved the three previews and requested removal of the superseded single-sheet set. Export paths and transition measurements are recorded in the integration document.

| Sheet | Playback | Proposed eight-frame visual progression |
| --- | --- | --- |
| `scream_rise` | Once | Begin at the approved grounded idle pose; gather and rise gradually, feet clearing the ground, open both long arms, tilt the skull up, and open the jaw into the initial scream. Finish at the sustained loop's opening pose and altitude. |
| `scream_loop` | Loop while the scream is sustained | Stay at the same airborne height, arms spread and jaw open, with restrained chest, jaw, branch and moss movement. Use eight distinct phases and have the last lead naturally into the first without a duplicate endpoint. No periodic landing, attack or whole-body lunge. |
| `scream_descent` | Once | Begin from a compatible loop pose at the same height; close the jaw, ease the arms downward, descend with legs extended, touch down and settle into the approved grounded idle. |

All three retain the approved idle's colors, lighting, size, two arms, readable gold eye and **192 x 248** native cell. Eight frames per sheet and timing are starting proposals, not approved outputs. Allow space for antlers, outstretched hands and raised feet without shrinking the creature. The final rise pose and loop entry, loop exit and descent entry, and descent end and idle entry need comparison at identical scale and anchor. If no suitable open-armed pose is available at loop exit, select a compatible exit point during implementation rather than snapping or modifying approved pixels.

Proposed implementation: the rise and descent depict a visual vertical offset inside a fixed cell; the loop stays at that offset. Gameplay owns collision, world position and any actual flight, and must not apply a second visual displacement on top. Exact altitude, attachment offset, interrupt handling, duration, combat purpose and any sound or effects remain undecided and do not follow from the art. Record actual pivots and test transitions in Godot after approvals. No separate scream damage, particles or audio are implied.

## Grounded scream and dramatic death: separate sheets

The user wants the death sequence split into two one-shots to give each action more animation frames: **grounded scream → dramatic death**. Neither is the airborne scream. Each is a proposed eight-frame source in a 4-by-2 grid; this is a starting frame count, subject to source review.

- **Grounded scream:** begin at the planted idle, brace both root feet against the same ground line, rear the torso and skull back, spread the two long arms and open the skull jaw to scream. Keep both feet grounded throughout; no lift-off, step, flight or ground movement. Finish by closing the jaw and easing into a grounded, exhausted pose usable as the next sheet's starting pose.
- **Dramatic death:** start from that grounded recovery pose with the jaw closed; stagger, buckle through the knees and twisted torso, reach down and collapse into an inert recognizable pile of moss, roots and skull. Keep the jaw closed throughout, with no renewed scream or screaming pose. Allow root feet to move as the body collapses. Do not insert damage, impact effects or another creature.

Use Leshen's approved idle for identity, lighting, visible eye, scale, and the **192 x 248** cell. Compare the scream's final frame and the death's first at the same anchor and scale, and review the collapse and inert end. These sheets do not set gameplay death timing; playback, interruption and any audio remain implementation decisions. The grounded scream and silent death sources are approved and exported. The user requested removal of the superseded death set.

## Idle source brief

The user requested the idle animation after liking the single-image Leshen concept. Use that concept as the primary appearance reference and the existing forest monster sprites for pixel language. Starting plan: eight right-facing poses in reading order, looping, within consistent 192 x 248 native cells. Begin neutral, gradually lift and settle the shoulders and cloak with a small breathing motion, then return to the starting pose for a seamless loop. Keep the rooted feet, head, antler shape, body proportions, colors and intended anchor stable; allow only subtle connected moss movement. Do not bake an attack, displacement or separate effect into idle. Actual source layout, native readability, loop seam and timing remain to be checked after source approval.

## Asset and approval status

Approved-source exports and their review status are listed in the [Leshen Godot integration record](<Leshen/Leshen Godot Integration.md>). The latest walk, charge, jump, attacks, scream and death preserve approved source bytes but still require review for transparency, eye visibility, playback and transitions. The new scream and death exports are available for review. No engine resource or runtime test is recorded. Follow the [Monster Creation Guide](<../../Monster Creation Guide.md>), and obtain approval of each new source before exporting. Coordinate visuals with [Leshen Attack Design](<Leshen Attack Design.md>).
