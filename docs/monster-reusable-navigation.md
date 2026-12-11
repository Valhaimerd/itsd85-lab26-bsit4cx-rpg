# Reusable Monster Navigation

Ancient Forest, both Monster AI Arena and Leshen Control Arena layouts, and Game Terrain QA use one shared platform navigator. All ten regular forest monsters and Leshen use their own standing collision shape and movement limits. Compatible actors share the generated graph for that map. Each actor keeps its route and traversal state.

The AI chooses where to go and when to attack. The navigator receives a destination from perception, last-seen memory, roaming, or an active-wave pursuit sample. Wisp uses grounded routes between local hover states. Boar's attack charge remains a combat action. Leshen can charge on the ground and uses his ordinary air speed during a jump.

## Map onboarding

1. Put the map's stationary terrain collision under one terrain root. Use enabled rectangular shapes or solid collision polygons on the terrain collision layer. Ordinary floors, 45-degree ramps, static one-way platforms, and ledges are supported. For a one-way drop, give the source platform its own collision body so the actor's collision exception applies only to that platform.
2. Bind the terrain root to the map-owned service with `set_terrain(terrain)`. Let the new collision enter the physics world before calling `mark_ready()`. Rebind and publish a new generation when replacing the map. The arena and Stage 1 integrations wait two physics frames.
3. Configure the actor's `MonsterNavigator` after applying its species stats. Supply its standing rectangle, walking and airborne speeds, gravity, and jump impulse. The navigator uses the live body's collision mask, floor angle, and floor snap length. An actor without an upward impulse gets no jump links.
4. Check that the intended route works in both directions when it is supposed to. Walking through a one-way drop requires a separate valid return route. Use the smallest and widest profiles relevant to the map. On Stage 1, scheduled monsters need at least two distinct, clear authored spawn anchors connected to the main route in both directions. Leshen's summit path is checked in both directions.
5. Press **F8** in a debug build to see support samples and traversal links for the first available profile, active routes, and each actor's last rejection reason. A route segment blocked by a live obstacle appears red. Test actual arrivals on jumps, drops, and ramps.

## Regular monster perception

All ten regular forest monsters use a six-tile (768 scene-unit) detection radius in every direction. Solid terrain blocks sight. One-way platforms remain transparent to the sight ray. Directional attacks still use the species' own triggers and hitboxes.

A direct hit adds short-lived threat for the actual attacker. An unengaged monster records the attacker’s position at impact. Ongoing burn and poison leave targeting and memory alone. Losing sight sends a monster to the saved contact point. A visible, reachable challenger can replace the target after a short grace period.

Unengaged monsters choose reachable endpoints and move in short legs with pauses. On 35% of rolls, they favor endpoints toward a coarse two-tile area around the nearest eligible player anywhere on the map. The hint can cross solid terrain and only influences the choice of reachable endpoints. Each leg has a fixed destination and uses the slow roaming gait.

After 30 seconds of playable wave time, Ancient Forest samples eligible player positions every 10 seconds on the host, starting at expiry. Monsters can follow those samples at chase speed from anywhere on the map. Combat, attack commitments, scripted boss actions, and traversal keep priority. When regular monsters or Leshen lose sight and are free to move, wave pursuit takes priority over last-seen searching. Boar discards old waypoints when it starts a charge and replans from where it lands. The navigator tries pending detours before moving on to another eligible sample or a reachable approach. A walk step on a lower floor directly below the monster counts as a failed pursuit route. All route searches use the existing navigation budget.

Leshen, Golem, Troll, and Moss Monster resist incoming knockback and forced displacement from class abilities. The shared monster catalog assigns regular-monster immunity by species ID. Damage, status effects, and the monster's own traversal use their normal rules.

On LAN the host controller owns target choice. It favors proximity, adds decaying direct-hit threat, and requires a lead before switching. The encounter provides spawn context and clears departing actors. Ranged monsters can remain engaged across a gap if they have a clear shot. Route checks for challengers share the existing per-tick search budget. An attack already in progress keeps its target and facing rules as long as the target is eligible, or resolves under its usual miss or area-hit rules. Leshen checks other eligible players through his own perception and retains his authored encounter behavior.


## Route execution

Paths use directed walk, ramp, jump, ledge-fall, and one-way drop links. Generation checks support, body clearance, and swept flight at the physics timestep. Committed moves use the actor's physical speed, wait for landing, and recover from the actual support on a miss. A failed step after a temporary movement interruption can retry when movement returns. Collision exceptions for one-way platforms remain scoped to the source platform until the entire body clears it.

Choosing a new roam point starts a fresh route, even when the point is close to the previous goal. If a grounded route fails on a ramp or one-way platform join, the navigator can retry after the foot settles at least two scene units from the last search or changes verified floor support. Retries use the normal search delay and per-tick budget. Live source projection checks narrow contact on a walkable ramp when a nearby flat is at a different height. It chooses the verified contact closest to the grounded foot. Walk-link sweeps accept narrow ramp contact at adjoining edges and still check body clearance all the way across. Landing, spawn, and graph samples use the regular support width.

Solid temporary obstacles register in the `monster_navigation_obstacle` group. The service refreshes nearby cached obstruction checks as a wall appears, moves, or disappears. The navigator tests a routed move for a crossing at contact. If a monster has finished its route and is walking directly, it uses the same crossing check after 150 ms of blocked forward movement against the same solid collider. The crossing requires normal takeoff and landing support, body clearance, and the profile's current air speed. If the crossing is unavailable, the navigator requests a live detour or waits for the obstacle or route goal to change. Wall of Flames stays solid and continues dealing damage through its normal damage area.

The arena and Stage 1 retain legacy route data for older QA callers and Stage 1 compatibility fallback. Supported gameplay uses generated routes. In LAN play, the host runs the navigator and clients receive the resulting monster positions, animation and health through existing snapshots. Raw moving platforms, destructible terrain, tile-map collision adapters, wall climbing, and general free flight require their own integration. Temporary Fire Mage walls are the supported dynamic-obstacle case.

## Verification

The regular-monster perception fixture verifies the range boundary, rear detection for all ten species, a solid wall, and Treant pursuit of a last-seen or hit-time position after the Archer moves. A separate Ancient Forest check verified Treant movement toward the Archer and continued pursuit after the Archer left sight. The older Treant and Boar Map 2 pit, Wolf roam route, and Leshen damage alert fixtures also failed with the previous perception code. The current shared arena pit-return fixture passed both layouts.

Godot 4.7.2 headless tests exercised real traversal in both arena layouts, all ten regular profiles, Leshen charging and dropping between levels, and Wisp hover. Geometry and motion fixtures covered ramp seams, offset jumps, solid ceilings, stacked one-way platforms, interrupted drops, midair movement recovery, wrong-platform landing, and multiple temporary walls.

The short-walk regression covered both approaches, an interrupted walk, early wall removal, a safe detour using upper platforms, and a blocked route that resumed on removal or a reachable goal change. The low-wall jump occurred after nine blocked physics ticks at 60 Hz. Live Wall of Flames checks in Ancient Forest showed Wolf and Treant taking damage and burning on both approaches, then resuming pursuit after expiry. At ramp `(43, 8)` Wolf waited on the ramp support and moved onto the next platform after expiry. Arena checks used a live wall to verify Wolf's detour over a one-way platform and the wait under a solid ceiling. Leshen crossed a full wall with clearance, including while charging, and waited under a low ceiling.

Ancient Forest passed with 11 valid Wolf and Giant Spider spawn anchors each, four valid Boar and Wisp anchors each, and Leshen's summit route in both directions. Wolf reached the upper routes from the left pit and wide hollow. A temporary obstruction kept a scheduled monster pending until an eligible anchor cleared. The encounter smoke covered both final-wave defeat orders, defeat, and quitting an active wave.

The 27 November Ancient Forest follow-up exercised both western downslopes, the western uphill return, and the eastern ramp-to-platform join against all ten regular profiles. All four placements produced routes. Boar and Treant advanced on both western descents and the return uphill, and Treant resumed pursuit from rest at the eastern join. The regression also covers two Treants on the pit ramp at once. The LAN loopback confirmed that the host's Treant pursuit was visible to a stationary guest. [Ancient Forest slope and wave plan](superpowers/plans/2026-11-27-ancient-forest-slope-and-wave-audio.md)

The desktop measurements and scope limits are recorded in the [universal navigation plan](superpowers/plans/2026-11-25-universal-monster-pathing.md). The [Ancient Forest balance plan](superpowers/plans/2026-11-25-monster-balance.md) records the roster and combat changes.
