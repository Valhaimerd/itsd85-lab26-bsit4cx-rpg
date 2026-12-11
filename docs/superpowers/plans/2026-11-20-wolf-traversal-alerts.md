# Wolf Traversal, Alerts, and Attack Bounds Implementation Plan

> Planning only; no code changes are authorized by this document alone. The user confirmed the damage-alert and attack-rectangle rules below.

**Goal:** Make Wolf use the same reliable terrain traversal for pursuit, last-seen investigation, damage alerts and roaming, and trigger its bite only within the requested rectangle.

**Architecture:** Expand the existing arena surface graph to represent reachable walk, ramp, jump, fall and one-way drop transitions, and give all four behaviors a single transition executor. Keep perception, destination selection, route execution and bite eligibility separate. The graph is authored for this QA arena first; this is not a claim that arbitrary maps will work automatically.

**Tech stack:** Godot 4, GDScript, AStar2D, CharacterBody2D and physics queries. One tile is 64 native pixels / 128 arena units; Wolf's maximum jump is 70 native pixels / 140 arena units.

## Confirmed requirements

- Keep the existing six-tile forward detection, two-tile all-around awareness and solid-wall occlusion; one-way platforms do not block sight. Existing idle sound and attack timing remain.
- Pursuit and last-seen search must use valid paths over slopes, up reachable blocks and one-way platforms, down ledges, and through one-way platforms when appropriate. Preserve a last-seen position rather than continuously updating from an unseen player.
- Roaming must be able to use the same kinds of reachable transitions. The existing weak bias toward the player's general location applies only beyond six tiles; at or inside six tiles roaming is neutral until detection or another alert. Respect solid collision and jump limits.
- A real, valid hit alerts Wolf to the player who caused it even if Wolf did not previously detect them. Do not let invalid hits or terrain collisions produce alerts.
- Wolf's attack trigger rectangle is 3/4 tile high by 1 1/4 tiles long; 1/4 tile covers the Wolf-side part. It must not start a bite when the target stands a full tile above.
- Fix visible stutter and direction oscillation on approaches and before jumps; retain natural landing and avoid repeated impossible jumps.

## Confirmed damage alert and attack geometry

1. **Unseen attacker:** Record the eligible attacker's position on a successful hit and navigate to that point. Track their live position only after normal detection; a later successful hit refreshes the alert.
2. **Attack trigger geometry:** Use an axis-aligned rectangle relative to Wolf's ground-contact origin: vertically from 48 native pixels above its feet to its feet, and horizontally from 16 native pixels behind its center to 64 native pixels ahead, mirrored with facing. At the arena's 2x scale this is a 160-by-96-unit rectangle, x = [-32, 128] when facing right and y = [-96, 0]. The player's body center must be inside it.

## Current gaps

- `scripts/platform_route_graph.gd` picks the nearest point without proving that Wolf can reach it; the arena graph in `scripts/monster_ai_arena.gd` covers only a few surfaces and lacks the mountain and complete upper block routes.
- `scripts/monster_wolf_ai.gd` combines route following, direct walking, reactive jumps and separate horizontal-only roaming. Replanning can replace a transition during its approach, while a path result doesn't ensure a safe launch, landing or wall clearance. An automatic jump currently does not establish a reusable route across the whole obstacle.
- The current bite start test permits almost one tile of vertical separation, and is separate from its contact test. The arena currently has no established Wolf hurtbox/damage-source pipeline, so an alert cannot honestly be called integrated until actual player attacks carry an attacker and a successful hit to Wolf.

## Proposed implementation

### 1. Surface graph and physically meaningful links

- [ ] Inventory actual arena solid surfaces, upper ledges, pit bridge/floor, both mountain slopes and boundaries. Define points with unambiguous surface identity, foot position, safe landing interval and one-way/solid properties.
- [ ] Author directed transitions for walking, climbing/descending 45-degree ramps, edge fall, one-way drop, jumping up or across, and transitions onto solid block tops. Do not connect through a solid underside or beyond the 140-unit jump and available horizontal movement. Check body width and overhead clearance, not just center points.
- [ ] Choose start and goal from reachable surface candidates, not simply the closest graph point through a wall. Return an explicit unreachable result. AStar2D can select a route, but collision checks and a finite, committed transition must execute it.
- [ ] Cover the two screenshots in both directions, pit in/out, mountain both sides, paths over/around the center block, and a genuinely unreachable or enclosed destination. Test with the actual arena shapes and 60 Hz physics.

### 2. Shared stable route executor

- [ ] Introduce explicit states such as plan, approach launch point, jump/airborne, drop, land, follow slope, arrived and blocked. Pursuit, alert, search and roaming request destinations; they do not implement their own movement shortcuts.
- [ ] Lock each jump/drop decision until landing or a bounded failure. Add waypoint tolerance/hysteresis, avoid reversing direction each frame, and replan only when the target meaningfully moves, a transition fails, or its surface changes. Avoid resetting approach progress on every 0.4-second refresh.
- [ ] On failure, stop pushing/jumping against the obstruction, temporarily exclude the failed edge, try a valid alternative, then search near the nearest reachable point. Bound retries and ensure no teleport, wall clip, unsupported jump height or endless jitter. Use seeded tests to check progress and count direction flips/jumps.

### 3. Investigation, damage and roaming

- [ ] Last-seen and damage-alert targets use the same movement executor as pursuit. On arrival inspect/look both ways for about three seconds; if unreachable, investigate the nearest reachable point and time-limit the search. Normal sight reacquisition immediately takes priority. Downed/ghost eligibility remains as previously specified, without granting live hidden positions.
- [ ] Connect Wolf to the actual player hit/damage event with source attribution and successful-damage validation. Inspect the arena player's existing attack/projectile architecture first; if it only targets fixed dummies, add the smallest QA adapter or test hook rather than pretending an unconnected method is gameplay damage. Verify attacks from both sides, blocked/missed attacks, repeated damage and invalid or ghost sources.
- [ ] Choose roaming destinations on connected reachable surfaces, including different heights. Execute jumps, falls, drop-throughs and slopes with the common executor; alternate with existing 1–3 second look/pause and varied travel. Beyond six tiles, use the existing weak coarse bias toward the player; within six, use neutral choices. If no eligible route exists, pause and choose another, avoiding edges with unsafe landings.

### 4. Facing and bite

- [ ] Create one named function for the trigger rectangle. Face the detected eligible player before evaluating the mirrored region, including when close behind; don't let turn logic chatter. Check solid occlusion. Preserve the existing telegraph, lunge, cooldown, one-hit limit, impact attachment and sound.
- [ ] Distinguish attack **start** eligibility from the active bite's contact area; a target moving out during wind-up may cause a miss. Neither rectangle may cause damage through a solid tile.
- [ ] Test exact boundaries, facing both directions, close overlap, above/below, on same ground, and a full tile higher, with the player moving during wind-up. Use native and fixture-scale units explicitly.

### 5. Verification and handoff

- [ ] Add deterministic tests under `tests/` for route outcomes, traversal transitions and attack boundaries, damage attribution, sight loss/reacquisition, roaming both sides of the six-tile threshold, ghost/downed behavior, single hit and impact sound/effect. Retain the existing Wolf pit and obstacle regressions.
- [ ] Run the arena through Godot, visually observe both reported setups plus repeated jump/landing cycles and roaming on all levels. Record blockers, failures, actual results and any leak warnings; do not infer visual/audio success from headless assertions.
- [ ] Update `docs/wolf-detection-navigation-plan.md` with actual implementation and verified limits. Other nine monsters retain their own AI plans; do not present Wolf's behavior as their completed AI.
