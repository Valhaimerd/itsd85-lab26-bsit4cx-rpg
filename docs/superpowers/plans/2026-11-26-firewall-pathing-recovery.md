# Wall of Flames Pathing Recovery Implementation Plan

**Status** · Implemented and verified in Godot 4.7.2 headless tests on 26 November 2026. Android playtesting is pending.

**Goal** · Help a monster recover when its walk stalls against Wall of Flames. Jump when the existing movement profile and terrain allow it. Otherwise take a safe detour or resume when the wall expires.

**Architecture** · Keep the existing contact-first crossing and add a short stall check for grounded walking with an exhausted route. Both paths use the same crossing and detour logic. The existing host-side simulation remains authoritative.

**Tech stack** · Godot 4.7.2, GDScript, and the existing headless fixtures.

## Evidence

- The old Wolf and Boar path reacted when the body reached Firewall contact. It tried a normal jump with clearance checks and a one-second repeat limit. The contact check explains the remembered behavior.
- The shared navigator already checks contact on a blocked route step. After the last step is consumed, its short direct walk checks for floor support and can keep asking the body to walk into a wall. The generic 0.6 s stall check only rejects a route when a step remains.
- A headless probe started a Wolf-sized body at x210 with a completed route. It set a target at x272 and inserted a low solid wall at x241. After 70 physics frames the body was still at x213.93 and commanding a 120-unit/s walk. `wall_jump()` returned a valid crossing, but the navigator issued no jump.
- A second probe used the actual 48 × 120 scene-unit Wall of Flames and the current Treant. Treant reached contact and its profile could not clear the wall on that flat arena setup. The Wolf regression also confirmed a grounded wait while taking fire damage.
- The Leshen flat and low-ceiling tests initially failed in accelerated headless runs because their fixed test windows could end before the navigation profile was ready. Temporary copies that waited for the profile before casting both passed. Leshen took damage and crossed on the flat floor. Under the ceiling he waited and resumed pursuit after removal.

## Behavior and constraints

- Start with **150 ms of continuous blocked walking**. At 60 physics ticks per second this is about nine ticks. Measure actual forward motion after physics, with less than 15% of the commanded displacement over the window as the proposed trigger. Treat both values as tunable after the Stage 1 check.
- Require a grounded body issuing a walk command in the current physics tick and in forward contact with the same registered solid obstacle. Use the obstacle's collider identity. The flame damage area is wider than the solid and can deal damage before contact.
- Apply the fallback during grounded pursuit, last-seen pursuit and roaming where they use the shared navigator. Attack, charge, spawn, stun and root keep their current action rules. Wisp retains its airborne behavior.
- Keep normal body dimensions, terrain checks, jump impulse, effective air speed, collision and fire ticks. Preserve the existing 0.6 s handler for routed terrain stalls. Leave the wall's eight-second lifetime and burn rules in the skill code.

## 1. Recover the short walk when it reaches a solid wall

**Files** · `tests/monster_navigator_motion.gd`, `scripts/monster_navigator.gd`.

- [x] Add the low-wall regression to the motion fixture. First settle the actor and reach `arrived` at x210. Add an 8 × 32 solid registered obstacle at x241 with its base at floor y256, then aim at x272 while the old route is empty. Confirm the available crossing through `wall_jump()`. On the current build, the expected jump assertion should fail.
- [x] Record blocked forward walking in `observe_motion(delta)` after movement. Use the current walk command and the actual horizontal displacement. Use slide contact or the existing short forward probe to identify the registered solid collider. Keep the contact check local and avoid a route search every tick.
- [x] In `steer()`, consume the stall once the same wall is still ahead and the body can still walk. Reset the stall when contact, direction, grounding or movement intent changes, when progress resumes, and when the route or relevant obstacle is reset.
- [x] Share the current blocked-step crossing logic between the existing immediate contact path and the new short-walk recovery. Call `navigation.wall_jump()` and `_can_commit()` for the normal `active_edge` traversal. Use the current movement multiplier and current support at takeoff.
- [x] If the crossing is unsafe, request the existing live detour even when there is no route step to blacklist. If a detour is unavailable, wait for a relevant obstacle or goal change. Bound repeat checks for the same contact, using the current obstacle and retry state. A wall disappearing should wake the route promptly.
- [x] Run `res://tests/monster_navigator_motion.gd`. Mirror the low-wall regression, require one jump after the stall window and verify that it lands beyond the still-solid wall. Also exercise wall removal before the threshold, a walk command cancelled before the threshold, and the existing two-wall case. Verify that flat walking and the previous jump and drop checks still pass.

## 2. Verify behavior with live walls in Ancient Forest

**Files** · `tests/leshen_firewall.gd`, `tests/leshen_firewall_ceiling.gd`, existing wall and Stage 1 fixtures, `docs/monster-reusable-navigation.md`.

- [x] In the Leshen fixtures, prepare the navigation profile after terrain setup and before launching the timed wall. Bound the readiness wait and report its failure separately. Verify the flat and ceiling cases and run the left-side and charge fixtures. Apply the same readiness ordering to those fixtures if needed.
- [x] Check a real Fire Mage cast from both sides with Wolf and Treant. Confirm contact, ordinary damage and burn, a safe detour when one exists, and pursuit when the wall fades if there is no safe crossing. Check the real wall remains solid to enemies and that Fire Mage can still cross it normally.
- [x] Check a cast near a slope seam using the Stage 1 terrain. Require valid support and a safe landing. If the existing ramp contact probe demonstrates a false rejection at takeoff, reuse the narrow support exception only for the current grounded takeoff. Keep normal landing clearance.
- [x] Run the existing firewall collision, navigation-map and Stage 1 slope regressions. Check a host-side run with multiple monsters at a wall. Confirm a shared terrain graph is reused, the route-search budget holds, and clients receive the resulting movement through existing replication.
- [x] Update the navigation documentation with the measured stall timing and verified crossing, detour and expiry behavior.

**Balance decision** · The flat-arena Treant and Wolf cannot currently clear that full-height wall. The proposed fix retains their legitimate detour or wait. Making those profiles clear every full-height wall would require a separate change to jump reach or wall dimensions.

## Implementation verification

- The direct-walk regression failed before the fix with the body at x213.93 and no jump despite a legal crossing. It now launches after nine blocked physics ticks in each direction. Movement interruption restarts the timer. The waiting case also replans when the target moves to the near side inside the usual 72-unit replanning threshold.
- Wall removal, a two-wall sequence, a route around a live wall via a one-way platform, and safe waiting under an extended ceiling passed. The Wolf ceiling and detour fixtures now start on valid floor instead of inside the arena's ramp.
- Real Wall of Flames placement in Ancient Forest caused direct damage and burn for Wolf and Treant on both sides. They resumed pursuit after expiry. At ramp (43, 8), Wolf waited on valid current support and moved onto the adjacent platform after the wall expired. The wall was unreachable with that profile, so the existing takeoff support rules were sufficient.
- The Leshen flat, left-side, charge and ceiling fixtures passed after preparing their profile before casting. The Boar fixture verified collision and Fire Mage crossing. The fixture moves the Boar outside the damage area before the burn cleanup check so randomized fire stacks cannot kill it during that check.
- An ENet loopback match put three Wolves at one live wall. The host reused its prepared navigation graphs and recorded at most two route searches per physics tick. The guest received contact damage and displayed all three Wolves moving past the wall after expiry.
- Headless runs can report resource cleanup at shutdown after the gameplay assertions pass. In the Leshen charge fixture, the reported resource was Footstep.wav.
