# Godot sprite integration guide

Workspace guide, 13 November 2026. This guide and the linked class guides describe existing art and design decisions for a future Godot implementation. They do not implement gameplay, establish that reviewed assets are production-ready, or create Godot resources. Review the relevant source documents and actual files again when implementing: this is a dated snapshot, and another session may update assets.

## Find the right artwork

1. Read the Godot project's applicable `AGENTS.md` and this guide. Select the correct class, loadout and skill in the table below. Read that class's integration guide, identity, preset, skill design and linked animation registries.
2. Use the recorded native `RENDERED` PNG, not the AI `GENERATE` image or GIF preview, for the sprite sheet. Confirm the file exists, its version is selected, its source is approved and its review status is acceptable for the task. A registry's historical or candidate entry is not automatically active.
3. Copy/import the selected asset into the actual Godot project as appropriate and record the verified `res://` path there. These workspace-relative paths are **not** Godot resource paths. This workspace contained no Godot project and had no connected editor session when this guide was written.
4. Read the sheet's cell size, frame indices, rate and loop flag from its record. Many sheets are horizontal 64 × 64 cells, but some approved effects use larger cells or reuse a subset of a sheet. Do not infer frame count or action timing from a source image's layout.
5. Compare local anchors and any measured hand/weapon attachments against the actual body frames. A pivot in a JSON file may be estimated; treat an unknown offset as unknown. Keep effect scale, direction, layering and world-vs-local ownership explicit.
6. Use a 2D sprite animation mechanism appropriate to the actual project and Godot version. `AnimatedSprite2D` and `SpriteFrames` are one option; the [official 2D animation guide](https://docs.godotengine.org/en/stable/tutorials/2d/2d_sprite_animation.html) describes these resources. Set filtering and scaling to keep pixels crisp. A preview GIF may have a dark background and quantized colors; its timing is evidence for review, not necessarily gameplay timing.
7. Test the specific transitions, loops, attachment, facing, cancellation and cleanup in the game. Document what was tested and never silently repaint, replace or resize approved frames to hide a defect.

## Class and loadout guides

| Class | Integration guide |
| --- | --- |
| Warrior, double axe | [Warrior](<Warrior/Warrior Godot Integration.md>) |
| Rogue, dual daggers | [Rogue](<Rogue/Rogue Godot Integration.md>) |
| Archer, bow | [Archer](<Archer/Archer Godot Integration.md>) |
| Paladin, mace and shield | [Paladin](<Paladin/Paladin Godot Integration.md>) |
| Priest, holy staff | [Priest](<Priest/Priest Godot Integration.md>) |
| Fire Mage, staff | [Fire Mage](<Fire Mage/Fire Mage Godot Integration.md>) |
| Frost Mage, staff | [Frost Mage](<Frost Mage/Frost Mage Godot Integration.md>) |
| Arcane Mage, staff | [Arcane Mage](<Arcane Mage/Arcane Mage Godot Integration.md>) |

The user's selected loadouts and skills are listed in [listskill.md](<../listskill.md>). Class guides link to actual design and asset records; check those documents when facts conflict or a selected path is missing. User decisions and later corrections take precedence over earlier proposals. Never select an unapproved alternative simply because its filename has a larger version number.

## Skill icons and HUD handoff

Before mapping any class, read the [shared targeting and directional-input handoff](<C:/Users/Valhaimerd/Desktop/resources/mechanics/Skills/TARGET-SKILL-DRAG-WHEEL-PLAN.md#shared-handoff-for-later-characters>). It records the accepted target-wheel mapping, directional and ballistic guides, camera behavior, input ownership, progress and buffering boundaries. Match each skill's own design; the local Rogue and Warrior implementations are examples, not a complete shared production system.

For every class, check the [shared skill progress plan and roster audit](<C:/Users/Valhaimerd/Desktop/resources/mechanics/Skills/SKILL-PROGRESS-UI-PLAN.md>) for finite charge, wind-up and cast phases. Use one fixed-screen bar with the skill icon (bow arrow for bow phases), real gameplay progress, green completion held visible until release, approximately 0.7-second full/partial fade on release or cancellation, and held-control highlight. A tap-triggered wind-up already released fades on completion. Do not invent a charge or delay for an instant action; preserve each skill's early-release, phase and target rules. Warrior, Rogue, Archer, Paladin, Fire Mage and Priest have separate local QA scenes using the reusable control; Frost and Arcane remain to be integrated.

Use the [phase 2 skill icon mapping](<C:/Users/Valhaimerd/Desktop/resources/docs/Integrations/CHARACTER-SKILLS-PHASE2-INTEGRATION-PLAN.md#skill-icon-mapping-and-hud-handoff-17-november-2026>) for each fixed class loadout, shared Dash and Revive, candidate files and unresolved reviews. The mapping is based on filenames, not a production approval or Godot resource manifest. Follow the linked HUD and selection plans for placement and preserve Archer's ammunition/kick exception. Phase 2 is underway one character at a time, starting with Warrior; selection layout work remains paused. Verify actual imported paths, transparency, class switching and gameplay binding as each class is implemented; workspace paths are not `res://` paths.

## Character sound handoff (15 November 2026)

**Camera-based audio requirement:** World sounds become quieter as their source moves farther from the active local camera view center and louder as the camera approaches. Calculate distance in world coordinates independently of camera zoom. Camera panning, including skill targeting, changes the listener position. Use the actual impact or placed-effect position for detached effects; sounds attached to moving objects follow their source. Each multiplayer client uses its own view. UI and music use their own non-positional mix.

The current mapped character QA scenes implement a provisional linear fade over 1,800 world units. New scenes must explicitly reuse or implement this behavior; it does not automatically apply to every Godot scene. Verify near and far sources, camera panning, unchanged positions at multiple zoom levels, moving sound sources, overlap and final mix. The distance is a QA tuning value, not a final balance decision.



Each class integration guide lists existing current WAV files for its actions and skills. Mappings remain **proposed candidates** unless explicitly confirmed in the class guide. A filename or folder is not proof that the sound has been auditioned, selected or implemented. Archived files under `sounds/old` are not active alternatives when a current counterpart exists. The Priest guide records the confirmed Radiant Burst impact sound for enemy and ally recipients; exact cue timing and self-target handling remain to be verified.

- Use class-specific footstep candidates at validated grounded contacts, not every animation frame; stop scheduling on airborne states or interruption. Jump, landing and dash candidates follow their actual gameplay events. Confirm whether and when down and revival cues belong to the affected character; interrupted revival is not successful revival.
- Treat basic swing or release and impact as separate events. A missed melee attack may still have a swing; a hit cue follows a confirmed eligible hit. Projectile collision and terrain-sound rules need selection. Preserve each skill's actual formation, hold, release, channel, cancellation and collision rules; do not turn an audio cue into a damage, healing or status event.
- Do not infer that a file loops or should be restarted on every repeated hit from its name. Audition each candidate with the real action, resolve one-shot versus loop and fade/tail behavior, tune levels and overlap limits, and stop new cues on interruption as appropriate. Existing project audio conventions and gameplay authority own playback and synchronization.
- Import selected files into the actual Godot project and verify its real `res://` paths and import settings; these workspace links are not resource paths. The class-specific down/revival WAVs use WAV format tag 3 (IEEE floating-point); test import and playback in the actual project. The Python standard-library WAV reader used for inspection could not decode that format; this does not establish a Godot incompatibility. No audio was auditioned and no runtime or multiplayer playback was tested.

## Monsters

For monster bodies, attacks, detached effects and audio, read the [Monster Godot Sprite Integration Guide](<../monster definitions/Monster Godot Integration Guide.md>) and its stage-specific handoff. The [forest monster integration guide](<../monster definitions/Stage 1-2 Monsters/Forest Monsters Godot Integration.md>) maps the ten regular monsters and their selected sounds and records event and cleanup decisions. Monster body cells use a separate 128 x 128 exception; Leshen has a 192 x 248 exception. Review each actual asset and export record; a design does not imply an approved or runtime-ready export.

## Body movement and gameplay ownership

Keep character body animation separate from world-space movement and separate effect sprites. The relevant character preset defines input, facing, transitions, allowed movement and interrupt rules. Physics/gameplay controls velocity, gravity, collisions and actual ground contact; a walk or dash animation must not duplicate world displacement. Do not invent missing death, landing, directional or attack sheets.

Jump/fall changes, held poses and attack variants must follow the selected class's rules. When a class requires switching attack variants mid-cycle, preserve the attack phase and already-applied events. Stop, pause or resume visual states as their own documented lifecycle requires. Preserve existing sprite roots and fixed orientations; calculate effect offsets from the right source frames, not another character's coordinates. The class guides distinguish source approval from native review and gameplay readiness.

## Downed and revival animations

Read the [shared downed and revival plan](<Downed and Revival Action Plan.md>), its linked class plan, the applicable class integration guide and current animation registry. Resolve each character's actual approved, exported and reviewed sheets individually; a plan does not establish that another class has artwork or that a review candidate is active. Ordinary `fall` is an airborne descent, and `stand_up` is a crouch recovery; neither automatically substitutes for a downed or revival animation.

| Visual state | Trigger and playback | Transition |
| --- | --- | --- |
| `down` | On the authoritative down event, play the character's involuntary collapse once. | Its end leads into the downed pose when grounding and the game state permit. |
| `downed_loop` | Loop the closed-eyed resting pose while the character remains downed. | Continue until a successful revival or another authoritative state transition. |
| `revived` | On a successful revival, play the character's recovery once, from the downed pose toward their own idle. | Return to the appropriate living animation when recovery finishes and the actual gameplay state permits. |

In multiplayer, revival is a nearby hold by a living teammate with visible progress; moving away or attacking interrupts it. An interrupted attempt must not play a successful revival. The game foundation also specifies expiry to ghost, eligible next-wave returns and stage recovery limits; see [game foundation](<C:/Users/Valhaimerd/Desktop/resources/docs/GAME-FOUNDATION.md>). Gameplay or network authority determines these states and recovery outcomes, not a sprite frame, animation completion, eye reopening or preview GIF timing. Ghost appearance and return/exit artwork, next-wave living return visuals, airborne downing, early revival during the collapse, contact/clearance and loop exit synchronization remain undecided; do not invent behavior for them.

Compare the actual down endpoint, loop seam, loop-to-revival endpoint and recovery-to-idle at the same scale and anchor, including weapon grips, eye state, ground contact, facing and mirrored playback. A standing anchor is not automatically the grounded position of a lying pose. Warrior's exports and the approved V2 Rogue and Archer loop/revival exports remain `review_required`; the latter two are selected in the isolated QA scene with documented sprite-local offsets. See each class integration guide and registry for actual paths and settings. The QA offsets align a visible-bottom proxy and do not establish anatomical contact or smooth playback. Do not silently repaint frames, mark candidates production-ready, or generalize their coordinates to other characters.

Rogue, Paladin, Priest, Fire Mage, Frost Mage and Arcane Mage also have approved-source down, loop and revival exports recorded as review candidates in their class guides and registries. Their occupied bounds differ at transitions and their loop breathing requires playback review. Fire's exported RGB was preserved without palette normalization; exact FIRE_STAFF_PALETTE_2 compliance is unverified. None of these facts establish gameplay implementation or runtime readiness.

Each of the eight classes also has an approved-source ghost float-loop export in its `Ghost/` folder, recorded as a review candidate in its registry and class integration guide. The float can visually be reused during ghost movement as planned, but no separate ghost appearance or return/exit artwork is approved yet. See the [ghost visual plan](<Ghost Character Visual Plan.md>); spectator controls, ghost visibility, transition timing, loop playback, alpha behavior on different backgrounds and Godot runtime remain unverified. Use the native RGBA sheet rather than the charcoal-backed GIF preview.

### Character sheet index

All 32 links below are existing `RENDERED` PNGs with eight horizontal **64 x 64** cells, indices 0–7. Each source is approved, but every export is a **review-required candidate**, not an active or runtime-verified choice. Read the class guide and registry before importing; paths are relative to this workspace guide, not `res://` paths.

| Class | Collapse | Downed loop | Successful revival | Ghost float loop |
| --- | --- | --- | --- | --- |
| Warrior | [Down](<Warrior/Downed/Down/RENDERED_WARRIOR_DOUBLEAXE_DOWN.png>) | [Loop](<Warrior/Downed/Downed Loop/RENDERED_WARRIOR_DOUBLEAXE_DOWNED_LOOP.png>) | [Revived](<Warrior/Downed/Revived/RENDERED_WARRIOR_DOUBLEAXE_REVIVED.png>) | [Ghost float](<Warrior/Ghost/RENDERED_WARRIOR_DOUBLEAXE_GHOST_FLOAT.png>) |
| Rogue | [Down](<Rogue/Downed/Down/RENDERED_ROGUE_DUALDAGGERS_DOWN.png>) | [Loop](<Rogue/Downed/Downed Loop/RENDERED_ROGUE_DUALDAGGERS_DOWNED_LOOP_V2.png>) | [Revived](<Rogue/Downed/Revived/RENDERED_ROGUE_DUALDAGGERS_REVIVED_V2.png>) | [Ghost float](<Rogue/Ghost/RENDERED_ROGUE_DUALDAGGERS_GHOST_FLOAT.png>) |
| Archer | [Down](<Archer/Downed/Down/RENDERED_ARCHER_BOW_DOWN.png>) | [Loop](<Archer/Downed/Downed Loop/RENDERED_ARCHER_BOW_DOWNED_LOOP_V2.png>) | [Revived](<Archer/Downed/Revived/RENDERED_ARCHER_BOW_REVIVED_V2.png>) | [Ghost float](<Archer/Ghost/RENDERED_ARCHER_BOW_GHOST_FLOAT.png>) |
| Paladin | [Down](<Paladin/Downed/Down/RENDERED_PALADIN_MACESHIELD_DOWN.png>) | [Loop](<Paladin/Downed/Downed Loop/RENDERED_PALADIN_MACESHIELD_DOWNED_LOOP.png>) | [Revived](<Paladin/Downed/Revived/RENDERED_PALADIN_MACESHIELD_REVIVED.png>) | [Ghost float](<Paladin/Ghost/RENDERED_PALADIN_MACESHIELD_GHOST_FLOAT.png>) |
| Priest | [Down](<Priest/Downed/Down/RENDERED_PRIEST_STAFF_DOWN.png>) | [Loop](<Priest/Downed/Downed Loop/RENDERED_PRIEST_STAFF_DOWNED_LOOP.png>) | [Revived](<Priest/Downed/Revived/RENDERED_PRIEST_STAFF_REVIVED.png>) | [Ghost float](<Priest/Ghost/RENDERED_PRIEST_STAFF_GHOST_FLOAT.png>) |
| Fire Mage | [Down](<Fire Mage/Downed/Down/RENDERED_FIREMAGE_STAFF_DOWN.png>) | [Loop](<Fire Mage/Downed/Downed Loop/RENDERED_FIREMAGE_STAFF_DOWNED_LOOP.png>) | [Revived](<Fire Mage/Downed/Revived/RENDERED_FIREMAGE_STAFF_REVIVED.png>) | [Ghost float](<Fire Mage/Ghost/RENDERED_FIREMAGE_STAFF_GHOST_FLOAT.png>) |
| Frost Mage | [Down](<Frost Mage/Downed/Down/RENDERED_FROSTMAGE_STAFF_DOWN.png>) | [Loop](<Frost Mage/Downed/Downed Loop/RENDERED_FROSTMAGE_STAFF_DOWNED_LOOP.png>) | [Revived](<Frost Mage/Downed/Revived/RENDERED_FROSTMAGE_STAFF_REVIVED.png>) | [Ghost float](<Frost Mage/Ghost/RENDERED_FROSTMAGE_STAFF_GHOST_FLOAT.png>) |
| Arcane Mage | [Down](<Arcane Mage/Downed/Down/RENDERED_ARCANEMAGE_STAFF_DOWN.png>) | [Loop](<Arcane Mage/Downed/Downed Loop/RENDERED_ARCANEMAGE_STAFF_DOWNED_LOOP.png>) | [Revived](<Arcane Mage/Downed/Revived/RENDERED_ARCANEMAGE_STAFF_REVIVED.png>) | [Ghost float](<Arcane Mage/Ghost/RENDERED_ARCANEMAGE_STAFF_GHOST_FLOAT.png>) |

The recorded GIF previews for all classes use **100 ms per frame, once** for `down` and `revived`; `downed_loop` and `ghost_float` repeat with durations **170, 160, 170, 170, 160, 170, 170, 160 ms**. These are preview settings, not approved gameplay timing. Native downed and revived PNGs use thresholded alpha; the ghost PNGs preserve sampled RGBA. GIFs are quantized and composited on charcoal and are not the transparent game assets. Check the registry's exact transform, hashes, status and QA for the selected class.

### State routing and integration checks

- On an authoritative multiplayer down event, use `down` once and then `downed_loop` while the player remains downed, subject to actual grounding and the open interruption rules. A teammate's interrupted hold never triggers `revived`. On successful teammate revival, transition from the loop into `revived` once, then to the appropriate living animation as gameplay permits.
- If the downed window expires, gameplay enters the ghost state; display the class's `ghost_float` only when ghost visibility is chosen. The same float can accompany grounded ghost movement and jumping under gravity; terrain and platform collision remain active, and the camera follows the ghost. On an eligible next-wave return, the planned ghost fade precedes the living return, but no appearance/fade sheet or living return transition has been approved. Do not treat ghost float completion as a gameplay event or reuse `revived` automatically.
- Compare actual endpoints and loop seams, facial details, gear, silhouettes, anchor and ground contact at native scale and in mirrored playback. Avoid relying on frame bounds alone as measured body contact. The selected candidates have known vertical differences and subtle loop motion; consult each class guide and registry. Do not repair approved frames by silent per-frame shifts or recoloring. Fire's downed action palette matching is unverified.
- Test alpha, fringes and ghost visibility on multiple backgrounds; check the game's actual import, filtering, world-versus-local placement, state authority, transitions, interruption, camera, scene cleanup and runtime. No live playback or Godot behavior is established by these records. The approved-source status does not waive the review-required status.

For the shared health pickup, see the [health-orb export and review record](<C:/Users/Valhaimerd/Desktop/resources/mechanics/Health Orb/Health Orb Export.md>) and [gameplay concept](<C:/Users/Valhaimerd/Desktop/resources/docs/GAME-FOUNDATION.md#health-orb-pickups>). The approved-source native sheet is review-required; gameplay owns attraction, collection and healing.

## Effects, repeated instances and shared statuses

Before using an effect, identify whether its sheet represents one particle, a cluster, a projectile, a tiled segment or a whole animation. Use independent instances where effects need separate positions or lifetimes. A cluster cannot give independent motion control over dots already baked into its frames. Document spawn condition, variant, rate/distribution, coordinate space, attachment, motion already in the sprite, lifetime, layer, interruption and cleanup. Unchosen rates, area, pivots and instance caps remain tuning decisions.

An emitter can follow its owner while emitted particles remain in world space. Never assume this behavior: each skill document specifies whether each instance follows the caster, target, projectile or a fixed point. Stop births when the actual effect ends; allow previously emitted visual-only particles to fade where the skill permits, and clean up finite instances when scenes or owners disappear. Pool only if appropriate to the actual project and profiling.

Gameplay controls damage, healing, collision, statuses, projectiles and network authority. Animation frames, visual-only impact bursts, particle births and completion signals must not independently create extra hits or effects. Visuals can mirror authoritative events; if network synchronization is introduced, document authoritative state, observers and late joins without requiring identical random particles unless chosen.

For concrete examples, see the [Fireball, Battle Banner and Blizzard integration plan](<Godot Sprite Integration Plan.md>) and the individual class guides. The existing shared [embedded projectile fade](<Projectile Embedded Fade.md>) explains target-following versus fixed terrain contact. Normal sprite placement, aim rotation, collision, shared status anchors and game-level timing remain unverified until implemented and tested.

## Document and verification rules

Use a single clear mapping per actual action or component: sheet, cell, exact frame subset, recorded rate/loop, owner/location, trigger, transition, effect of cancellation, cleanup and unresolved tests. If gameplay timing is undecided, do not turn a GIF preview speed into a combat rule. Keep source approval, exported-file QA, real-time playback and Godot runtime testing distinct. Record any `review_required` status and meaningful known defect; do not promote an asset because a file exists.

Markdown directs the person or assistant doing the integration; it is not executed automatically by Godot. Existing JSON files are artwork metadata and are not an implemented loader contract. If the game later needs automated asset loading, choose and implement a validated data format after inspecting that actual project's version and architecture.

## Locomotion loop continuity (14 November 2026)

Frame 1 and the final frame must show distinct phases of the same movement cycle. In a zero-indexed eight-frame clip, frame 7 should lead into frame 0 at the same cadence as the other transitions. Use a distinct motion phase in every frame. Small color or detail changes alone do not make a repeated pose distinct. Track each leg through contact, support, lift and swing across the seam. For creatures with more than two legs, track the leg groups. For hovering creatures, continue the hover motion across the seam. Check the source and exported frames, then watch several repetitions at the intended playback speed. Apply this rule to new and revised locomotion loops. Use it when reviewing existing exports and record any failed checks before planning replacements.
