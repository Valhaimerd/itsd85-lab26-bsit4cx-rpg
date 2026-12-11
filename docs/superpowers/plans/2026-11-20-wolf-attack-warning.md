# Wolf Attack Warning Implementation Plan

**Status:** Partially implemented in Monster AI Arena. See implementation notes below.

**Goal:** Give players a visible half-second warning before Wolf starts its existing bite.

## Proposed sequence

1. When a living, visible player enters the existing approved bite-start rectangle and Wolf is grounded and off cooldown, face the player and enter a warning state. Use the existing mirrored 1 1/4-tile-wide by 3/4-tile-high trigger, not the damage hitbox.
2. Stop horizontal movement and play Wolf's existing idle animation. Gravity and collision stay active. For 0.5 seconds, rapidly pulse a faint white tint over only Wolf's visible pixels. Starting point for QA: four brief pulses, with a modest peak brightness; tune the exact strength for readability against both Wolf's idle colors and the arena.
3. Lock the chosen facing when the warning begins. If the player moves away during the warning, Wolf still performs the committed attack in that direction. The existing active-contact and solid-wall checks decide whether it hits; moving away can make the attack miss.
4. Remove the tint, play the existing attack sound and begin the existing bite animation and lunge. The current active-contact window and one-hit rule remain. The 0.5-second warning is **additional** to the attack's existing approximately 0.2-second animation wind-up, so earliest contact is about 0.7 seconds after the warning begins. Keep the existing post-attack cooldown and idle-sound trigger.
5. If Wolf is removed, defeated, or loses a valid attack state during the warning, clear the tint and stop the sequence. Ghost/downed targets cannot be damaged; switching monsters must not leave a flash or audio behind. Do not add a new stun or death mechanic as part of this change.

## Visual approach

Use a temporary Godot shader/material override or equivalent that mixes the sprite's existing RGB toward white while preserving alpha, texture detail, animation frames and the approved sprite assets. Plain white `modulate` alone does not brighten an untinted sprite. Save and restore any pre-existing material/color and clean up on every exit. The effect is a tint pulse, not a white silhouette or a new generated sprite. Verify left/right facing and overlapping statuses so the warning does not permanently overwrite another visual effect.

## Implementation and checks

- Add a dedicated warning state and timer to `scripts/monster_wolf_ai.gd`. Keep warning timing independent of frame rate and prevent normal pursuit/roaming from moving Wolf during the warning. Freeze facing for the committed warning and bite.
- Ensure attack audio plays once at the start of the bite, not once per flash. Existing contact effect and impact sound occur only on a valid hit.
- Add focused tests: warning begins only for an eligible player in the trigger; horizontal position stays fixed during warning on level ground; four pulses occur within 0.5 seconds and tint is restored; no attack or damage occurs early; the bite starts once after 0.5 seconds; walking out produces a miss; walls block damage; death/removal and player ghost/down states cleanly end or miss; cooldown and another later warning work.
- Playtest in `scenes/MonsterAIArena.tscn` using both directions, with Wolf on a platform and a slope. Inspect the warning at normal game scale and verify sound timing. Existing navigation gaps and jitter are separate outstanding work; don't claim this warning fixes them.

## Faster obstacle and jump response

The user clarified that faster reactions apply to **all jumpable obstacles**, not just fire walls. Rework Wolf's general jump and route executor for solid blocks, platforms, ledges and temporary obstacles during pursuit, last-seen investigation, damage alerts and roaming.

- Look ahead and identify valid launch points before contact when possible. If Wolf reaches a jumpable obstruction while grounded, check the body-sized jump arc, landing and overhead clearance promptly and start a valid jump without waiting through a long generic retry cooldown.
- Separate a first valid jump decision from recovery after a failed or unsafe attempt. Do not remove all safeguards: unsuccessful jumps must not cause rapid repeated jumping, jitter, wall clipping or endless retries. Replan or select an alternate route when a jump is blocked or impossible, and reconsider promptly after the obstruction changes.
- Preserve the 70-native-pixel jump-height limit and existing collision rules. Decide which obstacle is traversable using actual geometry and available motion; a faster decision does not imply Wolf can jump through solid walls or exceed that height. Fire-wall crossings have the separate requirements below.
- Measure time from detection or first contact to launch in both directions for ordinary one-tile blocks and platforms, as well as open-air fire walls. Check moving and stationary approaches, narrow launch areas, low ceilings, blocked landings, unreachable walls, failure recovery, and route changes. Test the real arena physics and visually inspect for jitter before claiming the timing is fixed.

## Fire-wall traversal and route selection

User request: Wolf should be able to jump through/across Fire Mage's walls; when a wall is positioned beneath a solid ceiling as in the screenshot and the jump is blocked, Wolf should find an unblocked route instead. Apply this to pursuit, last-seen investigation, damage-alert pursuit and roaming. The user confirmed Wolf should jump over the flames. It should anticipate the wall and react promptly, without walking into it or pausing for several seconds before attempting a jump.

- Discover the existing `fire_test_barriers` Area2D instances as temporary obstacles. Their current wall is 48 scene units wide and 120 high; the separate damage area is 80 units wide. The active wall must affect routing from formation through expiry and be removed from navigation when it disappears. Replan when walls are created or removed, including multiple walls and placement overlapping the current route.
- A clear jump must use a collision-aware trajectory, Wolf's actual body width, 140-scene-unit (70-native-pixel) jump height, the wall and the overhead solid geometry. One-way platforms retain their existing semantics. Never teleport, tunnel through a solid ceiling, bypass collision, or leave Wolf continuously jumping against it. Decide clearance against the wall itself and separately test the larger damage area.
- Feasibility is not yet established: with the current 105-scene-units/second horizontal speed, a 140-unit jump and a 120-unit wall, the ideal time with feet above the top is about 0.34 seconds, or 36 units of travel. The 48-unit wall plus Wolf's 46-unit body needs roughly 94 units of horizontal clearance. Thus the present motion cannot be assumed to clear it, even without a ceiling. Test a suitable airborne speed adjustment for a clean jump without increasing the 70-native-pixel height. Do not silently change wall dimensions or call the jump complete without a physics test.
- Detect an approaching wall early enough to reach a valid launch point, rather than waiting for body contact. Use the general faster obstacle-response logic above: calculate the launch point from the actual jump arc and full body width, and start the jump promptly once grounded and clear; do not apply the multi-second failed-jump retry delay to a newly detected, valid crossing. Recheck rapidly when a wall appears, disappears, or moves onto the current path, without recalculating or reversing direction every frame. Measure reaction and approach times during QA rather than claiming a specific unverified latency.
- If the solid ceiling prevents the chosen traversal, invalidate that transition and search the existing terrain graph for a physically reachable alternate route, such as available surrounding ledges. Detect blocked routes and stop/retry only when the obstacle changes; do not path through walls, track an unseen player live or repeatedly jump in place. If no alternate route exists, remain at a reachable safe point until the barrier disappears or the route changes.
- Aim to clear the fire damage area, while applying the existing fire damage/burning if Wolf actually enters it; preserve attack-warning state transitions and do not play a bite when the player is outside the established attack rectangle. Recheck navigation after landing and after damage alerts without interrupting a committed safe jump.
- Verify open-air crossings from both directions, prompt launch before body contact, reaction time, touching versus clearing the damage zone, the illustrated low-ceiling case, a genuine alternate route and a completely sealed case, wall spawn/removal during a route, multiple walls, and collision-safe behavior while a wall appears near Wolf. Check damage, burning, wall lifecycle, and no endless jumping or oscillation. Visually playtest in the arena; graph search alone does not prove the route is executable.

## Decisions to confirm

The committed attack direction and extra 0.5 seconds above are recommendations that follow the existing attack design's commitment rule. The specific tint strength and pulse frequency are initial QA tuning values, not final approved artwork or balance.


## Implementation status — 20 November

- Wolf now enters a 0.5-second idle warning with a four-pulse shader tint, locks facing, then runs its existing attack. A headless test checks stationary warning, timing, material restoration, a single attack cue, committed facing and a miss after the player moves away. The warning tint has not been visually checked at game scale.
- For an open-air same-level fire wall, Wolf checks a sampled body-sized solid-terrain arc and uses faster horizontal jump speed without increasing the 140-scene-unit jump height. Headless tests crossed in both directions without taking damage. If the arc is blocked or the launch is too close, Wolf stops rather than jumping repeatedly. A low-ceiling test verified this stop, not an alternate path. The sampled arc ignores one-way platforms; safe landing and multiple-wall cases remain unverified.
- General obstacle jumping still uses its prior 2.5-second retry. A reduction to 0.5 seconds caused repeated jumping and a failure on the existing upper-route regression, so it was reverted. The requested general faster reaction and pathfinding around blocked fire walls are not complete.
- The existing upper-route, pit-related and attack bounds tests were run; some runs reported Godot resource-leak warnings at exit. Full in-game visual and audio QA remains.
