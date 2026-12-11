# Treant AI and Branch Sweep: QA planning draft

**Status:** The user approved the QA rules below on 20 November 2026. The initial arena implementation is available for QA. No new artwork is authorized.

## Existing evidence

- Monster AI Arena key 3 currently shows a Treant attack preview, not autonomous AI, damage, health or death. Wolf and Boar have provisional autonomous controllers; general collision-derived pathing is still incomplete.
- The existing lineup contains Treant idle (8 frames, 150 ms), move (8/100 ms), attack (12/100 ms), death (10/100 ms) and jump (8/100 ms). The attack preview plays the body animation at 1.5× (15 FPS, 0.8 seconds total). The selected IDLEMATCH variants and approved-source sprite exports retain their existing review caveats.
- The documented attack is a stationary one-sided Branch Sweep: wind-up, forward cleave, recovery, one hit per target and solid terrain blocks damage. Its old `T` values are draft values and do not establish the arena's current 64-native-pixel tile. No root is required. The existing sweep VFX is an eight-frame 64×64 one-shot, aligned to the branch; its position and native playback remain review-required.
- The arena manifest has Treant idle, attack, impact and death WAV entries; idle and manual attack-preview cues already exist, but real combat and death events do not. Fire Wall is solid for enemy bodies and contact damage is separate.

## Approved first QA rules

1. Reuse Wolf/Boar's six-tile forward and two-tile all-around detection, solid sight blocking, living-player eligibility, last-seen investigation, hit-time attacker alert, and weak roaming bias only outside six tiles. Use bounded searches, without tracking an unseen player. The user explicitly selected these rules for Treant in initial QA.
2. Advance more slowly at 75% of Wolf's QA speed; retain the previously requested 70-native-pixel jump. Use the existing terrain helpers only where physically valid for Treant's own measured body, with one-second retry and safe obstruction handling. Measure its collider against the sprite and test actual pit, ledges, slopes, solid blocks and Fire Walls. Generated graph navigation is not yet connected and alternate routes are not guaranteed.
3. Stop and idle for a subtle 0.3-second warning, lock facing, then run the existing 1.5×, 12-frame branch attack without moving its roots. Use a 3-second cooldown after the animation. The user selected these warning, facing, animation-speed and cooldown rules. Playtest readability against the faster animation.
4. Start a sweep only when an eligible player is in the proposed forward reach and a clear strike is possible. Use approximately 1¼ current tiles (80 native pixels / 160 scene units) of forward reach; choose vertical limits after checking the actual arm and player collider. Activate one or more mirrored hit shapes during the observed swing and limit each player to one hit per attack; block damage through solid walls. Animation frame alignment, precise geometry and above/below reach still require visual inspection and confirmation.
5. Start with 50 temporary QA HP, 20 test damage and collision-aware knockback, without root or stun. At zero HP cancel the warning/attack, stop motion, play Treant's own death animation and death cue once, and retain the corpse until reset. These are approved initial QA values, not final balance.
6. Spawn the existing sweep VFX at the branch at the actual swing, mirror facing and preserve its approved pixels. Play Treant's attack cue at commitment and impact cue only on confirmed hits; reuse shared idle scheduling after verifying it for Treant. Verify effect placement, attack timing, death and camera-based audio in a running scene.

## Verification after implementation

Check both facings, trigger and hit boundaries, moving and airborne targets, one hit per attack, solid-wall blocking, Fire Wall contact, player state changes, interruption/death and switching maps/monsters. Test a real 70-pixel jump, one-way drops, pit, block and slope on both maps. Inspect the branch effect and animation at game scale and listen to sound events. Report failed paths, leaks and untested cases; do not equate headless assertions with visual or audio review.


## Remaining implementation details

The exact body collider, vertical attack limits, strike-frame alignment, knockback magnitude and effect anchor remain to be measured against the actual sprite, player collider and terrain. Use modest collision-aware knockback as a QA approximation and record its value; do not treat these details as already user-approved measurements. Verify the 1.5× animation is readable with the separate 0.3-second warning. The current pathing helpers do not guarantee alternate routes, no jitter, or a jump within two seconds on all geometry.


## Implementation and checks

Key 3 now selects the Treant controller. It uses 50 QA HP, 86.625 scene units/s movement, a 48-by-72 scene-unit body, the 0.3-second warning and a stationary 15-FPS sweep. The provisional strike rectangle reaches 160 scene units ahead and 104 above its feet, with 20 damage and 180 scene-unit/s horizontal knockback. The sweep effect uses the existing sprite and a provisional branch offset. Treant uses the existing pursuit and traversal helpers; these are not a complete general navigation system.

Headless tests passed for both attack directions, single hit, solid-wall blocking, ghost immunity, death, idle/attack/impact/death cues, 50 HP, a solid-block jump, Map 2 pit drop and return, and an offset platform. Wolf and Boar checks passed after the shared movement-speed change. The running Godot arena was opened and Treant visually inspected at idle; full attack alignment, audible playback, all routes, multiple targets and interruption cases remain to be checked. Several headless tests report ObjectDB and resource-in-use warnings on exit.


## Hitbox and speed adjustment

The user requested body and attack rectangles matched to the marked screenshot. The initial approximation is a 40-by-68 scene-unit foot-anchored body and a forward 48-by-38 sweep beginning 4 scene units ahead of the body center, from 53 to 15 units above its feet. The center-based trigger uses the same vertical range and the first two-thirds of that sweep width, mirrored by facing. Movement increases by 1.25 times to 108.28125 scene units/s. The screenshot-derived sizes and alignment require live visual review.


## Trigger adjustment

The attack trigger now extends across seven-eighths of the sweep width, measured from its near edge; player body center still determines eligibility. This increases its forward limit from 36 to 46 scene units from Treant’s center. Hitbox geometry and movement speed remain unchanged.


## Trigger overlap adjustment

Treant starts its warning when the eligible player’s rectangular collision box touches or overlaps the trigger, including at its edge, subject to line of sight. Trigger dimensions remain unchanged; the player center no longer needs to enter the zone.


## Spacing adjustment

When a visible target is in the trigger zone, Treant stops pursuing during cooldown. Treant does not step back when the player is close; it stays in place and attacks when ready. `tests/treant_hold_range.gd` checks the close-range cooldown case. Live tuning remains open.


## Movement speed adjustment

Treant movement speed increased by 1.2 times from 108.28125 to 129.9375 scene units per second. Jump height and attack timing are unchanged.
