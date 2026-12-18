# Leshen boss AI plan

Status: agreed design, not implemented. Workspace handoff for the existing Godot Leshen control arena. QA values are provisional and need playtesting. Approved artwork is unchanged.

## Arena and navigation

Use the current `res://scenes/qa/monsters/boss/set1/set1boss.tscn` and its existing two maps, preserving manual Fire Mage and Leshen controls. Provide a separate key to toggle autonomous Leshen behavior without conflicting with existing controls. Reuse the arena's authored `AStar2D` surface graph and route types, while actual physics handles walking, jumping and dropping. Leshen pursues aggressively and uses bounded route retries if obstructed. The intended boss map is open, without one-tile caves; do not design for squeezing the boss through them. This does not prove existing routes work for its collider or jump.

## Perception and encounter clock

Detection is the union of a seven-tile forward rectangle, 3.5 tiles above and below Leshen, and a three-tile-radius all-around circle. One native tile is 64 pixels (128 scene units at 2x). Living player collider edge contact is eligible. Use terrain line of sight, excluding one-way platforms, and last-seen memory rather than tracking hidden positions. When no target is detected and idle, a 2% chance per second plays the grounded scream. Detection interrupts this idle-only scream.

The encounter clock starts only on first valid detection. In phase 1 the airborne scream becomes eligible after about 30 seconds. At the 50% health phase-2 transition, reset its timer to 60 seconds. Once started, a timer continues without detection; if it expires with no detected target, it remains due until reacquisition and a safe action boundary. Detection is disabled throughout rise, 1.5-second loop, and descent; the boss remains attackable. After the scream, reset the phase's timer and reacquire normally. No scream occurs before an encounter.

## Combat

Phase 1 prefers claw. Claw cooldown is 3 seconds and thorn cooldown 5 seconds; completing a claw resets thorn to its full 5 seconds. Phase 2 begins at 50% health. Claw and thorn share a 2-second cooldown; pick claw near, thorn farther away, subject to reach and line of sight. Use a 0.6-second general recovery between ordinary committed attacks, excluding repeated charge claws. Start cooldowns after the action completes. Phase transitions wait until a committed action ends.

Claw trigger extends 5/8 of its current 204-scene-unit forward attack reach (127.5 scene units), with player collider edge contact eligible. Root cast has a separate trigger circle with a 176-scene-unit radius, centered 128 scene units above Leshen's feet. Thorn is eligible within the forward detection length minus two tiles (five tiles for a seven-tile rectangle), with a clear projectile path. If too close to land the forward claw hit, back away to a valid strike position at one quarter of walk speed, or one quarter of charge speed while charging. Do not use hidden live positions when sight is lost.

Phase 2 root and charge are occasional; suggested cooldowns 12 and 14 seconds after their actions finish. Charge selection is independent of distance, but requires a detected eligible target and viable route. Both start with grounded scream followed by the 0.3-second white pulse. Other attacks have the white pulse before the attack. Preserve actual attack hit geometry, effects, sounds, root, knockback and one-hit rules. Root cast searches the existing five-tile-wide terrain region for exposed surfaces, with warnings at the chosen positions. Each erupting cluster uses a hitbox that follows its visible spikes through growth and retraction. A player's collider must overlap a spike to take damage and the two-second root, once per cast. The AI trigger remains separate from damage.

Charge lasts 4 seconds of wall-clock state time, including warning and attack pauses. While charging ignore thorn and root; pursue, pause for a 0.3-second white pulse and claw with no extra charge claw cooldown. A strike already committed at expiry finishes before charge ends. Use the existing grounded scream only for charge startup, not before every charge claw. A one-shot presentation must not duplicate hits. Do not claim claw continues moving during the warning: it pauses as requested.

## Implementation and verification

Separate AI decisions from manual input while sharing the existing action and damage lifecycle. Ensure root and projectile event ownership, remaining statuses, audio tails, scream timers, phase transitions and death cleanup survive switching, reset and map changes. Add automated checks for detection rectangle/circle and sight occlusion, first encounter and timer expiry/reacquisition, phase thresholds and cooldown resets, attack trigger edges, retreat positioning, charge expiry/commitment, AoE box damage deduplication, route failure, and manual/AI switching. Test both arena maps and realistic open-ground traversal, then review attack readability, sound, effects, terrain and multiplayer assumptions in live play. Existing graph nodes and manual-only attack implementations are not themselves proof that autonomous behavior works.

## QA implementation update

Once a safe one-way-platform drop alignment starts, Leshen keeps that alignment instead of interrupting it with a newly available attack. It is canceled if the remembered target moves away, the route becomes invalid, or the alignment times out. Committed attacks and the established attack priorities are retained. Headless edge cases pass on both QA maps; live play and arbitrary layouts remain unverified.
