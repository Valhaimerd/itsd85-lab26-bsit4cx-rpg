# Wolf detection, pursuit and roaming plan



Status: Partial prototype implemented in MonsterAIArena; later implementation notes and the Monster AI and Combat Integration Playbook supersede the original proposals below. Detection uses six-tile forward / two-tile nearby range and ignores one-way platforms for sight; a small shared AStar2D graph supports initial jump and drop transitions. A physics probe verified Wolf can drop into and jump out of the pit. Last-seen investigation, roaming, robust route following, upper-platform and unreachable-route testing, and runtime visual validation remain incomplete. Other monsters require their own behavior plans.



User-reported defects: Wolf repeatedly jumps beneath an unreachable solid tile and can stop when encountering a triangular slope. Verify retry limits and actual movement against the arena's collision geometry, including 45-degree slopes and solid undersides.



## Original behavior and target at planning time



The current Wolf controller restricts detection to less than one tile of vertical separation. It has no memory, platform routing, jumping or roaming, so it stops when Fire Mage is in the pit or in the air. One tile is 64 native pixels / 128 scene units in this fixture. Wolf's normal jump target is 70 native pixels of upward travel, as previously specified for monsters. Its existing lunge, damage, cooldown, attack sound and shared idle sound schedule must remain intact unless explicitly changed.



## Original proposed detection and memory



- Use a six-tile-radius circular range in front of the Wolf, plus a two-tile-radius circular awareness area around it. A tile is 64 native pixels; six tiles are 384 native pixels or 768 scene units at 2×, and two tiles are 128 native pixels or 256 scene units. Detection includes eligible players above, below or airborne within these regions; do not restrict it to a narrow horizontal strip.

- Use an unobstructed line of sight against solid collision walls and terrain. One-way platforms do not block vision from either side: they are traversable surfaces, unlike solid walls. Use dedicated filtering rather than assuming every collision on the world layer blocks vision.

- A visible, eligible player updates the remembered last-seen world position continuously. If sight is blocked or the player leaves detection range, investigate the last observed point, not the player's changing hidden position. Reacquiring sight immediately resumes pursuit.

- Reaching the remembered position triggers a roughly three-second search: pause, look both directions and inspect nearby reachable ground. If the player remains unseen, return to roaming. A blocked or unreachable last-seen point must lead to a reachable nearby search point; time-limit retries to avoid running against a wall indefinitely.

- Downed and ghost targeting rules are not changed here: the prototype currently targets only `alive`. Do not chase a ghost based on its live position. How downed players should affect monster aggro remains a separate decision.



## Pursuit and traversable terrain



- Keep horizontal motion active while the player jumps; do not require the player and Wolf to share the same vertical tile. Attack only when the target is actually in range, on the appropriate side and unobstructed; the existing bite remains a committed telegraphed action.

- Model reachable standing surfaces and their transitions: walk across connected ground and 45-degree slopes, jump to a reachable higher platform, and drop through a one-way platform when the target is beneath it. Choose a jump landing based on the 70-native-pixel jump limit and actual collision geometry; use real physics rather than teleporting or forcing the player to a similar height.

- In the illustrated pit, the Wolf can drop through the one-way bridge to investigate or pursue below, then jump back up through that bridge if the destination is reachable. For an elevated player, move to a valid launch point and jump onto a one-way platform; do not jump against a solid underside. A player in a short jump should not make the Wolf stop or trigger repeated unnecessary jumps.

- Solid walls block bodies, attacks and sight. Route around them only if a reachable path exists. Recheck the path after moving obstacles or missed landings; if blocked, investigate the nearest reachable point and resume searching instead of repeatedly jumping forever. If the target moves while a jump is underway, finish a safe landing before replanning.

- Use named navigation states and a finite replan interval, not a per-frame full-world search. Prefer a small terrain-surface graph or Godot-native navigation if it can represent one-way jumps and drops correctly. Explicitly verify these links; a generic walking-only navigation mesh is insufficient.



## Undetected roaming: recommendation



The requested behavior suggests a slow stalking loop: pause and look left/right, walk a short distance, pause again and repeat. Recommend variable pauses of roughly 1–3 seconds and short walks of roughly half to one tile, with ledge and wall checks. Facing changes and movement use the existing idle/move animations and established idle-audio schedule; no new artwork is needed.



The user clarified the roaming bias applies only when the player is far away: **outside a six-tile radius** (six 64-native-pixel tiles, or 768 scene units at the fixture's 2× scale). It stops at or within that radius. At each roaming decision outside that radius, use a weak, coarse bias toward the player's general horizontal side while respecting safe routes; allow occasional movement in the other direction. Inside the radius, use neutral roaming unless actual detection or last-seen investigation applies. The radius is measured in two dimensions. This is a gameplay awareness aid, not detection: it does not reveal the exact hidden position, allow attacks through walls, or update last-seen memory. The user approved allowing this weak far-distance bias through walls.



## Pathfinding research



**Isolated test, 19 November:** The user requested installation and testing. The community 2D Platformer Pathfinding demo was cloned outside the game at `C:/Dev/ITSD85-Game/platformer-pathfinding-evaluation`, revision `3bd8b4f48c50b8e1e93444db23f24fb8943d17d7`. Its repository did not include `project.godot`; a minimal local project file and evaluation scripts were added only to that copy. Godot 4.7.2 imported and ran it. Its sample map produced 56 graph points and a seven-point sample path; its sample enemy closed distance from approximately 185 to 12.5 scene pixels. A simple one-way-platform drop probe returned only the destination and no drop transition; one-way platform traversal is not demonstrated. Querying an empty graph produced a Godot error and returned no path. The source assumes `TileMapLayer`, whereas our arena currently constructs `StaticBody2D` cells. This was not installed in the game project and has not been tested with our Wolf, 70-native-pixel jump, 45-degree slopes or pit. Treat the demo as a useful reference, not a working integrated solution.



**Assessment, 19 November:** Prefer a project-owned platform graph using Godot's built-in `AStar2D`, with directed walk, jump, fall and one-way drop links, and a separate physics movement executor. For the current small arena, author graph points and links explicitly and verify them against the collision cells; later derive the same interface from the stage's actual tile data. This is a recommendation based on project inspection and documentation, not an experimentally proven implementation. A graph, path search and collision-aware movement still need to be implemented and tested. Profile and reuse graphs by movement profile rather than assume every monster has identical dimensions or jump behavior.



Godot provides AStar2D for graphs and AStarGrid2D for grids. A platformer needs directed walk, jump and drop links that obey gravity and actual collision; a simple grid alone does not establish those links. Godot navigation meshes and links can represent connections, but game code must execute the associated movement. The community [2D Platformer Pathfinding Tool](https://godotengine.org/asset-library/asset/4061) is a Godot 4.4 TileMapLayer/A* example, not a verified drop-in solution. Its [author documents](https://github.com/Thinh-T-Diep/2D-platformer-pathfinding-godot) incorrect edge cases, static-only tiles, hard-coded movement tuning and shared-graph limitations; one-way support and Godot 4.7 compatibility have not been verified. Use it as a reference or evaluate separately, not an immediate dependency. [GodotPlatformerPathfinding](https://github.com/Hobbes02/GodotPlatformerPathfinding) supports per-agent jump parameters but documents TileMap input and warns its path-following needs tuning; one-way behavior is unverified. The current arena uses individual StaticBody2D shapes rather than a TileMapLayer, so either external tool needs an adapter or different map representation. The Godot MCP can assist with editing and verification but is not the game's runtime pathfinder. Do not install a dependency or claim compatibility until verified. References: [Godot 2D navigation overview](https://docs.godotengine.org/en/stable/tutorials/navigation/navigation_introduction_2d.html), [AStar2D](https://docs.godotengine.org/en/stable/classes/class_astar2d.html) and [navigation links](https://docs.godotengine.org/en/stable/tutorials/navigation/navigation_using_navigationlinks.html).



## Implementation and verification



1. Separate eligibility, sight/range, last-seen memory and attack range; retain the existing attack and sound behavior. Cover horizontal, airborne, above, below, blocked and out-of-range cases.

2. Add collision-aware surface navigation and the 70-native-pixel jump, one-way drop and landing decisions. Test the pit, both upper ledges, slope, walls, and unreachable target; check no jitter, repeated jumps or wall clipping.

3. Add the investigation and roaming loop, with seeded test randomness and a bounded retry/search timeout. Verify loss of sight never updates the last-seen location from the hidden player and reacquisition responds promptly.

4. Verify downed/ghost transitions, switching monsters mid-attack or jump, attack cooldown and single-hit behavior, and no duplicate idle sound triggers. Check both visual runtime playback and the existing arena regression test.



Search and roam timing and final numeric thresholds remain provisional until playtested.





## Arena feedback and prototype at that time – 20 November



- Reported: Wolf repeatedly jumps when a player is one tile above a solid block, and can get stuck on the triangular slope. The route graph is manually authored and does not yet cover the mountain; route points alone cannot prove that a jump is physically reachable.

- The prototype now checks for solid overhead collision before a jump, spaces retries, permits 45-degree floor movement, and probes downhill ground farther ahead. Last-seen pursuit is bounded to ten seconds, followed by a three-second looking phase; roaming uses neutral choices nearby and the approved weak directional bias beyond six tiles. Bite impact attaches on a successful hit.

- Headless arena probes exercised a bite, ghost immunity, pit bridge drop and return jump, and walking down the slope toward a remembered position. This is not a visual playtest or proof of every approach and landing. In particular, paths around the solid upper blocks and mountain require further route links and playtesting; failed or blocked routes may still stop rather than find an alternate way. The other nine monsters retain their existing placeholder AI.





## Earlier attack previews – 20 November



The arena's other nine monsters now have manually triggered attack previews on K, using the existing Forest Monster QA attack animations, cues, effects, impact sounds and provisional sprite transforms. Spider and Wisp show their projectile and impact previews; Boar and Troll include their preview movement. These are stationary-monster QA previews, not autonomous AI, final gameplay hitboxes, damage, status effects or wall-aware projectile combat. Switching monsters removes the previous preview. Headless checks exercised each attack effect and both attack and impact cues with a nearby player; audiovisual positioning and sound levels still need live review.





## Ledge and block feedback – 20 November



Wolf now checks farther below a platform edge for a landing and retains horizontal movement while airborne. A one-tile solid obstacle can trigger a 70-native-pixel jump when the last-seen or visible goal is higher and clearance is available; the jump continues to steer toward the obstacle after initial wall contact. The six-tile sight and solid-occlusion rules remain unchanged. An arena physics probe exercised the right ledge to the mountain and the adjacent one-tile block, and the pit and combat probes were rerun. These fixes do not make the arena graph a general pathfinder; alternate routes and difficult geometry still require testing and authoring. Live visual playtesting remains outstanding.



## Earlier traversal and alert implementation - 20 November

The arena graph includes the mountain and upper block surfaces. Roaming can choose graph destinations at different heights. Last-seen following and roaming use the existing route follower, while direct pursuit still has separate shortcuts. Route waypoints persist instead of being rebuilt every 0.4 seconds; falling slows near a landing. The graph still chooses its start and goal by nearest point and does not verify every edge against the collision body or blacklist failed transitions. It remains a prototype rather than a completed shared collision-aware executor.

Wolf faces a detected player, and the bite-start test uses the approved 160-by-96 arena-unit rectangle with the player collision-shape center. Wolf has a QA hurtbox and responds to Fire Mage's regular hit API, recording Fire Mage's position for each successful direct hit. Ongoing burn ticks do not refresh the recorded location. At that time QA health was one million and death was not part of that change; current Wolf and Boar QA health is 50 and their death behavior is implemented.

Headless tests exercised attack bounds, direct and ongoing damage, staff and fireball hits, one roaming jump, a last-seen route across the upper formation, a mountain/ledge case and the pit. These do not establish every traversal route, alternate-route recovery, jitter freedom, other damage sources, or all one-way drops. Live game launch and an initial screenshot succeeded; the reported traversal scenarios still need a visual playtest. Some headless runs reported resource-leak warnings during shutdown.


## Current retry adjustment

Wolf and Boar use a one-second jump retry, including shared platform, obstacle and fire-wall jumps. A headless Wolf test exercised a ledge and jump onto the adjacent solid block with a one-second initial retry; Map 2 pit and fire-wall-contact regressions also passed. Route choice, clearance and unreachable terrain may still delay or prevent jumping; this is not proof of a universal two-second stall limit.
