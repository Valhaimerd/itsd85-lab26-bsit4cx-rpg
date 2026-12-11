# Leshen attack and encounter design

> **Leshen reset notice (21 November 2026):** This is a historical project copy. All prior Leshen body sheets, idle and portrait were deleted; claims below that they remain available or approved are superseded. Standalone effects and sounds remain. Read the authoritative resources workspace `monster definitions/Stage 1 Boss/Leshen/Leshen Godot Integration.md` for current status. Other monsters are unaffected.

Working plan, 14 November 2026. The user selected three attack roles: **one ranged, one melee and one area attack**. The ranged attack uses a thrown thorny branch; the area attack uses roots bursting from the ground around the Leshen. The user also selected one downward claw swipe toward smaller characters, a straight-flying branch, and ground cracks as the root warning. Remaining details and rules below are proposals for review. The chosen attack concepts are documented here; detailed combat rules, numerical values, animation timing and artwork are not yet approved or implemented.

## Role and encounter

The Leshen is a Stage 1 elite and an intelligent-seeming forest guardian, dangerous at several distances without being the final boss. Its attacks should be readable in side view: each has a distinct silhouette, a warning before danger and a recovery window. The player should be able to tell whether the danger is a forward swipe, an incoming branch or marked ground about to erupt. Avoid overlapping unavoidable attacks; actual encounter timing, targeting and balance remain open.

Its folklore inspiration is a shape-changing forest spirit with protective and threatening aspects; see [PBS Monstrum](https://www.pbs.org/video/leshy-the-slavic-lord-of-the-forest-ni1mmk/). Our three attacks are game-design proposals, not claims about historical folklore. See [Leshen Visual Design](<Leshen Visual Design.md>) for the user's chosen skull and moss appearance.

## 1. Melee: Downward claw swipe

**User-selected direction:** The Leshen raises and draws back one long claw arm, twists its body, and slashes downward toward the shorter player in front. Exaggerate the wind-up, body lean and follow-through for a terrifying miniboss performance. A separate restrained wood-and-leaf swipe may follow the claw; it must not conceal the arm. Recover toward idle. The previous horizontal-swipe preview is not approved.

**Readability and counterplay:** A visible high wind-up and clear downward arc warn the player. The intended safe response is moving away or avoiding the marked strike; exact vertical coverage, movement during the swing, hit rules and any knockback remain to be tested. This is one swipe, not automatically multiple hits.

**Potential art:** one `melee_attack` body action; optionally one separate one-shot slash accent and reusable confirmed-hit feedback. The body movement must work without the accent. Count, dimensions and visual direction are proposals.

## 2. Ranged: Thorn branch throw

**User-selected direction:** The Leshen throws a thorny branch as a separate projectile. Proposed animation: it readies one branch, exaggerates its shoulder and torso wind-up, throws with a strong forward follow-through, and returns to idle. Use the existing screen-right arm as the throwing arm, with one connected shoulder-to-hand path. The screen-left arm is the other arm; never leave an idle duplicate of the moving arm. Exactly two arms and at most two hands in each frame. Keep the branch in the throwing hand through wind-up; release to the independent projectile at the validated cue. Inspect every pose and correct any duplicate arms before source review.

**Readability and counterplay:** The raised throwing arm warns the player before release; the projectile then flies straight toward the target and can be avoided. A visible projectile does not decide collision. Exact aiming and direction lock, speed, collision, range and any status remain open gameplay decisions.

**Potential art:** one `ranged_attack` body action; one detached thorn-branch flight sprite or short loop; a small optional impact or despawn cue. Reuse one projectile instance per actual launch; gameplay controls its path and lifetime. No homing or repeating volley is implied.

## 3. Area: Roots erupt around Leshen

**User-selected direction:** Roots burst upward from the ground around the Leshen. Proposed body animation: it visibly rears back, raises or spreads its arms, makes an exaggerated ground-command gesture, then recovers. Cracks appear on the ground before roots erupt, warning players where the danger will be.

**Readability and counterplay:** In the side-view game, arrange distinct marked ground positions on each side where there is valid terrain; do not draw a top-down circle around the sprite. After the warning, roots erupt and retract or crumble. The intended response is leaving the marked area or otherwise avoiding the actual danger; platform behavior, safe spaces, air interaction, status and exact coverage are unresolved. The visible root cluster does not automatically define a hitbox.

**Potential art:** one `area_attack` body action; a separate ground-crack warning; one reusable root eruption and retraction one-shot, instantiated at multiple marked positions. Existing sprites cannot control individual roots baked inside a cluster. Decide the number and spacing of instances, ownership, synchronization and cleanup during implementation; avoid creating extra damage for each decorative particle.

## Mobility: target-directed charge

The user specified an **occasional separate charge** toward the target. Leshen keeps its ordinary walk; while charging, the charge/run animation temporarily replaces the regular movement animation. Proposed visual: a forceful forward lean, clearly alternating long-legged strides and moss cloak trailing behind, without scaling the body or baking travel into its frames. After charging, transition to idle or normal walk as the actual state permits.

Treat the charge as mobility, not automatically a fourth damaging attack. Gameplay supplies displacement and collision. Whether the charge can damage or push on contact, how it chooses or tracks the target, warning, duration, interruption, distance, edge or platform behavior and cooldown are open decisions. Do not infer a fixed direction or copy Warrior/Boar combat mechanics without agreement. An optional separate wind or dust effect is only a proposal, not approved art.

The user also requested a jump action, planned alongside the ordinary monsters in the [Forest Monster Jump Action Plan](<../monsters/Forest Monster Jump Action Plan.md>). It covers takeoff and ascent; there is no separate fall action. Charge-to-jump behavior remains undecided.

## Approved effect direction

On 15 November 2026 the user agreed to the proposed woodland visuals, the embedded branch that fades, and roots that retract. These are approved directions, not approved image sources. Each future source needs an explicit generation request and its own approval. Use the approved Leshen idle and relevant body animation as appearance and timing references, and resolve the [consistency review](<Leshen Consistency Review.md>) when aligning effects to body actions. Detached effect cells default to 64 x 64 native pixels; these measurements are visual targets, not attack ranges or colliders.

| Effect | Appearance and lifecycle | Placement |
| --- | --- | --- |
| Downward claw | Three thin bark-toned curved slash streaks travel downward with a few leaf flecks, then vanish. Proposed eight-frame one-shot. | Follow the striking hand and facing; keep gaps so the arm remains visible. Check the actual contact frame. |
| Branch flight | One twisted, pointed thorny branch with a few leaves travels straight; subtle wind streaks may convey speed. Visible length target about 30–40 pixels. A short flight loop is optional. | Spawn from the throwing hand at its measured release pose; gameplay owns flight and collision. |
| Embedded branch | On impact, a visible portion of the branch remains in the target or terrain, with a few bark chips, and fades away. Proposed eight-frame one-shot. | Anchor on the collision target or terrain; follow a moving target until faded. The displayed part must read as the same branch rather than a new projectile. |
| Root warning | A patch of dark ground cracks spreads, with loose soil stirring before eruption. It remains visible until that marked location erupts. | Place individual instances at chosen terrain points on either side, with no top-down circle. |
| Root eruption | Several crooked roots burst upward, pause briefly, retract and leave a little fading dirt. Proposed eight-frame one-shot, roughly 35–50 visible pixels high. | Reuse a cluster at each marked location. The visual does not independently add damage. |
| Charge debris | Small dark dust puffs and a few leaves emerge behind the feet and fade. | Spawn during charge and leave emitted particles in world space; stop spawning at the end. |
| Airborne scream debris | Sparse leaves and tiny bark fragments drift outward and downward. | Start during ascent, continue while screaming, and stop before descent. Existing particles finish independently. No damage implied. |
| Death debris | A few leaves and bark fragments scatter when the body lands, then settle or fade. | Spawn once at the actual collapse contact; no new damage event. |

Frame counts, playback rates, pivots, exact attachment coordinates, particle rates and spacing are starting proposals for later review. Reuse approved effects only after confirming visual fit and existing review status. Do not generate additional art during planning.

## Airborne scream and dramatic death

The approved airborne visual sequence has rise, sustained scream and descent body sheets. The death sequence uses a separate grounded scream, followed by the silent dramatic collapse. The airborne scream's gameplay trigger and effects remain undecided. The exported bodies remain review-required; see the [integration record](<Leshen/Leshen Godot Integration.md>) and [visual plan](<Leshen Visual Design.md>).

## Shared animation and effect workflow

- Body baseline: idle, normal move, occasional charge, jump, three distinct attack actions, a separate airborne scream and a separate dramatic death. A new hurt, phase, summon, teleport or transformation action is not implied by this plan. The scream's trigger, movement and gameplay meaning remain undecided.
- Leshen body actions use the user-approved **192 x 248** cell (width x height), consistent across actions; detached effects use the **64 x 64** default unless explicitly changed. Their visible size and attack range are separate decisions.
- Gameplay owns target selection, movement, damage, projectile motion, terrain collision, interruption and status. Each attack's body and effect should have an inspectable warning, execution and recovery. A visual frame or repeat of an effect must not create additional hits.
- Follow the [Monster Creation Guide](<../../Monster Creation Guide.md>) and source-approval workflow. Document each action's frame plan and exact reference before a separate explicit generation request. No assets or Godot resources are created here.

## Decisions for later planning

- Skull, antlers, eye details, stance and relative body size; review the chosen idle appearance before designing later actions.
- The exact melee warning, safe directions and contact.
- Branch formation, projectile speed, collision and impact visual; straight flight toward the target is selected.
- The detailed ground-crack design, root pattern, timing, range, platform behavior and whether the area attack applies a status.
- Attack selection, cooldowns, interruption and death cleanup, scaling, damage, arena and any phases; decide during encounter and mechanics planning rather than inferring them from artwork.
