# Fire Mage Phase 2 local QA

The live body manifest selects the approved Fire Mage Move V5. The free mitten and cuff ease through all eight frames, including the return to frame 1. The walk uses a 10 FPS loop and the existing four-native-pixel grounding offset.

**One-way platform update:** Fireball and its trajectory guide pass through enabled one-way platforms; solid terrain and eligible targets still stop the projectile.

18 November 2026. Open `res://tests/fixtures/class_qa/FireMageSkillQA.tscn` and press F6 to run this isolated test scene. The existing arena, Phase 1 body controller, shared joystick/HUD, enemies and downed ally remain separate from the other class QA scenes. The [asset manifest](fire-mage-phase2-manifest.json) records copied native sheets, frame sizes, SHA-256 hashes and current review statuses. The approved Fire Breath replacement is active. The [Phase 3 audio guide](fire-mage-phase3-audio-qa.md) covers its sound and the other Fire Mage cues.

The fixture mounts Fire Mage's own sprite using shared actor assembly. The same [class controller](../scripts/characters/fire_mage/fire_mage_skill_qa.gd) and [HUD](../scripts/ui/hud/fire_mage_skill_hud.gd) are registered for Ancient Forest. Use [Class Skill QA](../scenes/qa/characters/ClassSkillQA.tscn) for shared practice selection and the standalone fixture for repeatable tests.

The [scene parity check](../tests/fire_mage_scene_parity.gd) verifies Scorching Flames in the stand-alone fixture, Class Skill, Class Terrain, Game Terrain, both maps in Set 1 Mobs and Set 1 Boss, and Ancient Forest solo and LAN host simulation. The fixture, stage actor, and arena wrappers use the same Fire Mage controller for damage and Burning.

The Fire Mage body shader matches two action highlights to the approved COLOR_V2 idle. It maps hood pink `#E79BAA` to `#D27B8C` and pale skin `#FFE8CF` to `#EDB78B` at draw time. The same rule applies across the body library, including cast entry, hold and release, with the spectral ghost retaining its blue palette. Fire spell lights illuminate the arena and targets. The body receives ordinary character, ambient and status lights through its own receiver layer.

The lighting review rendered all 116 body frames at a fixed character light level and exercised Fireball, Fire Breath, Meteor and Wall of Flames through normal input. The light overlap regression covers the body receiver, world illumination during Fireball, wall and Meteor effects, and the Burning status light.

## Controls and behavior

- WASD or the left joystick moves; W jumps, S crouches, J or the attack joystick repeats a physical staff jab, Shift dashes in the facing direction; drag the dash button left or right and release to dash that way. Its guide shows the unobstructed dash distance. Q cancels and E revives the nearby test ally. The shared Dash cooldown is two seconds. Aim with arrow keys or drag a skill button. O launches a red hostile test projectile from the right. R resets the fixtures and Fire skill state. H applies test damage, I toggles dummy patrol, T downs the grounded mage, Y revives the downed mage, and U enters the ghost state while downed.
- Z / Fireball: hold and aim for formation. Early release cancels. Once ready, release fires one projectile that explodes on its first collision and damages nearby enemies. X / Fire Breath: hold until ready, then release for a timed fan locked to the chosen direction. A permitted dash or cancellation interrupts future fan deliveries. C / Meteor: hold, aim at a ground location and release when ready. Three separately launched meteors continue to the selected area after release, approaching from the side opposite the selected target. V / Wall of Flames: form the first wall and release to place it on selected ground. The first successful placement opens a six-second window for the next three walls, which use quicker separate placements. The skill control shows the wall count and a filling timer bar while that window is open. It stays highlighted while any walls remain active.
- Wall placement is rejected when its damage rectangle overlaps an active wall damage rectangle. Touching edges and vertically separate areas are valid. Invalid placement spends no wall. Wall contact damages enemies and refreshes one Burning status. Wall collision pushes the simple enemy fixtures aside, rejects placement if neither side clears terrain, and blocks the red hostile test projectile. A blue friendly test projectile is used by the automated check and passes through. These fixtures are not a general enemy or projectile implementation. Accepted hits from Tier I–III and weapon skills apply or refresh Burning through the shared Fire skill-hit handler. Basic staff attacks deal their normal physical damage. Burning ticks use the ongoing-damage path so they do not alert monsters as fresh hits.
- The shared screen-fixed progress bar shows finite formation and remains full while held. The skill buttons use the existing input ownership, cancellation, targeting wheel, camera panning, cooldown and late-input conventions. Progress and skill-specific durations below are temporary QA values.

## QA values and assumptions

The current formation time is 0.8 seconds and release recovery is 0.45 seconds. Fireball flies at 650 scene units/second with a three-second maximum life, a 48-unit blast radius, one 14-damage hit per eligible enemy and a two-second cooldown. Fire Breath lasts four seconds, ticks every 0.25 seconds for 3 damage and a 4-native-pixel outward push on each accepted hit in a 360-unit fan, and uses a five-second cooldown. Character-body push eases over 0.2 seconds and stops against terrain. Meteor uses a 720-unit selection range, 130-unit impact radius, three shots spaced 0.35 seconds apart, 20 damage per impact and a seven-second cooldown. Its QA flight currently travels directly to its locked landing point and ignores overhead terrain; collision and platform treatment require a gameplay decision.

Each wall lasts eight seconds and deals 4 contact damage every 0.5 seconds. The 12-second cooldown begins after the placement window closes and the last wall expires. Its QA barrier footprint is 48 × 120 scene units and its separately shown damage zone is 80 × 120 scene units. The window remains visible for its full six seconds when all four walls are spent. Canceled or blocked placement spends nothing, and a placement still being aimed at expiry is canceled. These are implementation assumptions for testing. Final wall balance remains open.

Burning lasts six seconds by default and deals 1 damage per second. The current fixed loadout equips Scorching Flames. With it equipped, the Fire Mage's tier and weapon skill hits refresh Burning to eight seconds and deal 15% more damage to enemies already burning, including burns started by another caster. The hit that starts Burning resolves at base skill damage. Burning still ticks for 1 damage per second. The status refreshes its duration without resetting the tick cadence. The actor's equipped-passive setting controls both effects.

## Verification and limits

`fire_phase2_behavior.gd` checks that only the first placement opens a six-second window, the four-wall cap and cooldown transition. `fire_phase2_skills.gd` checks Fireball early cancellation and collision, Fire Breath release and interruption, Meteor ground selection and independent scheduling, rapid second-wall placement, hostile/friendly test projectile interaction, and Burning refresh without duplicate visuals. `shared_dash_cooldown.gd`, `rogue_phase2_controls.gd` and `paladin_phase2_controls.gd` passed as shared regressions. The 24 copied assets and five icons were checked against their source SHA-256 hashes. The scene was launched in the connected Godot editor and its initial layout inspected.

On 18 November, targeting was changed so Wall of Flames projects to ground instead of allowing suspended placement. Meteor jobs record which side of the caster was selected and mirror the approach accordingly. QA visual offsets use the recorded staff-tip estimates and the measured lower bounds of the existing Meteor and wall sheets; these offsets do not edit source pixels. `fire_phase2_visual_alignment.gd` checks both Meteor approach directions, impact and flight contact offsets, ground targeting and a staff-tip formation position. Fire Phase 2 skill and wall regression checks also passed, and a ground-placed wall was inspected in the connected Godot scene. The user approved the additional Meteor explosion source; its separate eight-frame native sheet now plays once at the same contact as the existing crumbling impact, without adding a hit. `fire_meteor_explosion.gd` checks both sprites, the single hit, frame count and visual cleanup. A Meteor cast and impact were observed in the connected Godot scene; complete real-time visual transition review remains open.

Later on 18 November, Meteor contact was refined using the bottom of the visible rock. The first impact frame meets that contact point in either direction. Terrain occludes impact fragments below the surface. Each of the three landings resolves its own surface, including a raised solid ledge or a lower floor beyond a platform edge. `fire_meteor_ground_contact.gd` covers left and right contact and both terrain heights. The flight follows the resolved landing point.

The user subsequently chose a shallower fall like the blue reference lines and a spawn farther outside the visible screen. Local QA now uses a 1.6:1 horizontal-to-vertical travel ratio, mirrors it for the selected side, and starts the trajectory at least 256 scene units above the current viewport. Flight speed is 1,710 scene units per second, 1.8 times the former 950. The sprite and its smoke trail rotate with the travel direction around the same rock-contact point; no source pixels change. `fire_meteor_trajectory.gd` checks both directions, speed, off-screen spawning and lifetime, while the ground-contact, visual-alignment and explosion tests cover the existing landing behavior. Values remain QA tuning.

This is local QA, not a multiplayer or production combat implementation. Phone multitouch, safe areas, every visual transition and final balancing remain unverified. Effect attachment, 128-pixel effect placement, real enemy collision, complex terrain and full passive probability coverage need further review. The approved Burning V3 particle is emitted independently around burning enemies; placement and density need visual review. Existing V2 Fireball flight remains selected; V3 was not substituted.

## Fire Breath visual replacement

The approved formation, hold and four 64 x 64 flame variants are active. The hold uses a local offset for its measured two-pixel source-edge difference; no approved pixels were changed. On release, the QA scene spawns independently moving, short-lived visual flames in a locked cone. Their animations do not cause damage: the existing channel timer owns hit eligibility. Interruptions stop new emissions and future channel ticks; existing flames finish. R clears them. Old charge and single-fan assets were removed after the replacement passed QA.

`fire_breath_replacement.gd` verifies formation/hold, staff-tip offset, four variants, right/left directions, interrupted emission and cleanup. `fire_phase2_skills.gd` and `fire_phase2_visual_alignment.gd` also pass. The Godot scene was viewed while held and after release. Phone readability and smoothness of every transition remain review items.

## Aiming and Burning particle update

During Fire Mage formation the body follows current horizontal aim, or the selected ground target, and the staff attachment follows the facing. Neutral or vertical aim preserves facing. Fireball's thin straight guide starts at the staff tip and predicts the first collision using the same speed, lifetime, physics step and collision mask as the gravity-free projectile; moving targets may move after prediction. Fire Breath retains its directional indicator and locks on release. Future mage integrations should follow the shared aiming plan.

Burning now uses independently spawned V3 particles around the target. Their upward movement and final opacity fade are Godot-driven, and reapplication refreshes a single emitter. Damage and duration remain status-owned. Automated `fire_aim_burning_particle.gd` covers facing changes, ground-target facing, guide collision vs actual Fireball impact, emission, refresh and expiry. Fire Mage and Rogue regression tests pass. The Fireball guide and burning particles on the QA dummy were inspected live in Godot; particle placement across different enemy sizes needs further visual review.

## Meteor landing indicator

While the local caster aims Meteor, the cross marks the selected surface. A 390-unit line covers the horizontal span from the first impact's outer blast edge to the third impact's outer blast edge. It follows terrain across raised ledges and lower floors. Each queued Meteor uses the same surface projection when it launches. Cast range is 720 scene units, the outer centers sit 65 units to either side of the cross, and each impact applies its own 130-unit blast radius. Fireball's contact circle and the Wall of Flames placement guides are separate.

## Meteor explosion size

Each impact scales the approved explosion so its 48-native-pixel peak opaque width matches the individual meteor damage diameter (currently 260 scene units for a 130-unit QA radius). The impact surface remains aligned to the first-frame contact point; source artwork, damage and other meteor visuals are unchanged. Sprite asymmetry and animation phases make this an approximate visual boundary, not a replacement for the circular damage check. `fire_meteor_explosion.gd`, the ground-contact, trajectory and visual-alignment tests passed; an impact was inspected live.

## Fire effects and area update

Fireball damages eligible enemy hitboxes within its impact radius and scales the impact effect to its diameter. Fire Breath emits denser, independently randomized flames within its damage cone, pushes away, and starts its directional pointer at the staff tip. The approved V2 wall creation, hold and disappearance sheets replace the old project copies; its preview outlines the barrier and wider damage zone separately, and it emits cosmetic fire particles. Basic staff motion and hit effects render at 1.5× their former scale. `fire_mage_visual_combat.gd` checks blast and wall boundaries, Burning, both push directions, channel timing, staff-tip targeting, wall lifecycle and staff visuals. Local Godot visuals were inspected; gameplay values and phone readability remain to be reviewed.

## Fire Breath effectiveness guide

While aiming, the staff-tip arrow reaches the current `BREATH_RANGE`, and the sector edges and arc use the same `BREATH_HALF_ANGLE` and range as the damage check. Enemy eligibility uses its QA hitbox center; the guide does not imply that independent visual flames themselves deal damage. The defaults remain 360 scene units and 0.30 radians per side. `fire_mage_visual_combat.gd` verifies the origin, length and half-angle; Rogue guide regressions also pass.

## Fireball impact guidance

While aiming Fireball, the existing first-contact path displays a separate circle at its predicted collision, using `FIREBALL_RADIUS`. No impact circle appears if no collision is predicted before the projectile expires. The indicator updates with aim and current collision state; moving objects can change the actual impact. `fire_aim_burning_particle.gd` checks contact position, radius, real projectile impact and no-contact behavior.
# Skill lighting regression check

In the terrain and class skill QA scenes, the falling meteor has its own moving light. Firewall sparks no longer create individual lights; the firewall effect retains its light. A shared effect is attached to lighting once per scene. The `skill_light_overlap_regression.gd` test checks light ownership and lifetime, not rendered appearance or performance.

Meteor flight light uses a 139.1-scene-unit radius: 1.3 times the 107-scene-unit half-width of the widest 107-native-pixel visible flight frame at the current 2× sprite scale. Meteor impact light energy is 1.125, up from 0.9; its radius and gameplay damage remain unchanged. These settings are provisional pending visual review in both QA scenes.

Each burning target now has one orange, gently pulsing light associated with its existing burn emitter. Refreshing the burn reuses the emitter and light; expiration or target removal starts the existing light fade. Individual burning particles do not create lights. Both class and terrain QA were checked for attachment, refresh, following and expiry; visual balance and performance with many simultaneous burning targets remain unverified.



## Enemy wall collision and burn cleanup

The QA wall has a solid body on collision layer 6 for Wolf and Boar, in addition to its existing hostile-projectile area and wider damage zone. Their movement and charges collide with the wall; Fire Mage's movement does not. Touching it can still apply fire damage and Burning. A jump only crosses the barrier when the enemy physically clears it. Other monster AI and production collision layers need integration separately. Burning-status updates discard freed targets before assigning them to a typed node, so switching monsters while a burn is active does not access a freed instance.

`tests/firewall_enemy_collision.gd` exercises Boar charging from both sides, damage on contact, Fire Mage walking through, switching a burning monster and wall cleanup. Headless checks do not replace a live visual playtest.
