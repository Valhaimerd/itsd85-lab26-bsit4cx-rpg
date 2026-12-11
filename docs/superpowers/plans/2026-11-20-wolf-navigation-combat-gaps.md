# Wolf Navigation and Combat Gaps Plan

**Status:** Planned, not implemented. User confirmed downed-target, local multiplayer QA and death rules. This plan builds on [reusable navigation](../../monster-reusable-navigation.md) and supersedes arena-only detour limitations, not the approved Wolf attack design.

**Goal:** Replace Wolf's map-specific navigation with reusable, collision-aware traversal; resolve stuck-jump recovery, death, target eligibility and local multiplayer targeting; verify in actual gameplay.

**Architecture:** Build a surface graph from supported map collision geometry and Wolf's movement profile, use a single collision-aware route executor for pursuit, investigation and roaming, and keep combat state, perception and target selection separate. Godot's AStar2D finds routes; physics and actual landing checks determine whether a transition succeeds. Start with the existing arena's static bodies and one-way platforms, then verify a second independent test map. Future tile-based maps need a documented adapter; unsupported geometry must be explicit. Do not present this as support for every possible map.

## Approved rules

- Preserve 0.3-second faint warning, locked facing, 3-second post-attack cooldown, 1.1x normal speed, 70-native-pixel jump height, contact-first obstacle decisions, fire damage on contact and one valid hit per bite. Preserve current sprites, sounds, target rectangle and wall collision behavior.
- Wolf ignores downed and ghost players and seeks living players. A downed or ghost actor cannot be damaged or refreshed as a live tracked target. On an eligible successful hit, investigate that attacker's position at the hit; hidden attacker positions do not update unless another successful hit occurs or normal vision detects the attacker.
- First multiplayer QA uses local actors and actual source attribution; production networking/authority is deferred. No assumption that local tests prove network correctness.
- At zero health, immediately stop moving and attacking, cancel warnings and attached attack effects, restore the original material, play the existing approved death animation once and remain as a corpse until reset. Define airborne death through normal collision/gravity; do not teleport or fall through terrain. Launched independent effects retain their documented lifecycle. Do not change approved art or invent new death effects.
- Keep the six-tile forward / two-tile nearby detection, terrain line of sight and weak far-distance roaming bias. Choose between eligible living actors using a deterministic, stable rule: recommend nearest visible target, retaining current target while eligible unless a successful hit alerts Wolf to a different attacker; evaluate fairness and avoid target flicker. This rule is a QA recommendation, not a newly approved balance commitment.

## Phase 1: reusable surfaces and routes

- [ ] Inspect `scripts/monster_ai_arena.gd`, `scripts/platform_route_graph.gd`, `scripts/monster_wolf_ai.gd` and real collision layers, sizes, groups and platform semantics. Inventory solids, one-way surfaces, pit, center formation and 45-degree mountain; no hard-coded arena coordinates in generated graph.
- [ ] Implement an arena static-body/shape adapter that derives standing surfaces and contact positions from actual collision geometry, including rectangle cells, triangular slopes and one-way platforms. Treat unsupported shapes explicitly. Define a Wolf profile from its actual collider, gravity, normal speed and 140-scene-unit jump, with different profiles/cache keys available to future monsters.
- [ ] Generate directed walk, slope, safe fall, jump and one-way drop links with takeoff/landing, clearance and body-size checks. Never connect through solid ceilings or outside movement limits. Detect no reachable graph node or destination rather than selecting a nearest node through a wall. Validate graph reachability against real physics, not an AStar result alone.
- [ ] Use shared states: route, approach, jump/drop, airborne, land, blocked and arrived. Commit each transition until landing or bounded failure; only replan when destination or obstacle changes, a link fails or a transition completes. Replace fixed 2.5-second blanket retry with progress-based recovery, tolerances and brief failure backoff; avoid repeated jumps, direction jitter or walking off unsafe edges.
- [ ] Account for live fire-wall boundaries only after physical contact as approved. Normal-speed jumps can touch flames and take damage; no immunity, artificial teleport, increased horizontal speed or collision bypass. Mark a genuinely blocked edge and find a verified alternative; clear it on wall removal. Handle multiple simultaneous walls and a no-route case without reusing the hard-coded center detour.
- [ ] Build a second small collision map with different platform and obstacle placement and no manually authored Wolf routes. Verify ground, ramps, one-way rise/drop, solid blocks, pit, fire walls, reachable alternate routes and sealed/unreachable locations in both maps. Check movement/body clearance in both directions and enforce jump height and speed.

## Phase 2: combat, death and actor attribution

- [ ] Add an enemy damage interface carrying actual attacker identity and validated hit information. Connect Fire Mage staff, fireball and other applicable damage sources without treating burn ticks as a new sighting; misses, blocked hits, zero damage and ghost/downed sources cannot produce alerts. Avoid Wolf-only duplicated damage handling where an existing common contract works.
- [ ] Implement idempotent death transition for direct and damage-over-time hits. Stop AI, attacks, sound scheduling and hitboxes; restore warning shader/material, play the existing death once, keep the corpse and provide deterministic QA reset. Verify death during warning, lunge, jump, burn and navigation as well as repeated hits.
- [ ] Add a minimum two-actor local QA fixture and target selection per approved eligibility. Test target switching, stable ties, downing/reviving, ghosting, attacker alerts and line-of-sight occlusion. Preserve each actor's own last-seen location and do not track unseen live positions. Keep the networking work explicitly separate.

## Phase 3: runtime QA and handoff

- [ ] Add deterministic tests for graph discovery, valid/invalid links, route success, blocked routes, missed landings, jump retry frequency and wall creation/removal; use actual arena collisions and the independent map. Include the existing pit, warning, fire-wall, range and cooldown regressions. Ensure failed assertions or timeouts fail the test run; avoid claiming success from exit code alone if Godot logged an error.
- [ ] Playtest and capture the arena scenarios with real player controls, including the previously pictured blocked fire wall, repeat jump attempts, multiple walls, roaming, death, downed transitions and multiplayer local fixtures. Inspect timing, sprite alignment, sound and visible jitter. Record what was actually observed; screenshots alone do not demonstrate motion.
- [ ] Profile graph construction, replanning and frame time, including multiple monsters, then record limitations and representative mobile-device results if an actual device is available. Address or identify prior test-shutdown resource leak warnings.
- [ ] Update `docs/monster-reusable-navigation.md` and the Wolf integration notes only after observed behavior. List unsupported map shapes, actor profiles and network requirements. Keep the existing arena scene working and remove its hard-coded detour only when the generated route passes all relevant checks.

## Networking deferred

A later multiplayer phase must define server-authoritative target selection, damage, physics, pathing, replicated attack/death state and disconnect handling. Local QA is not a substitute for that work; do not introduce production-network behavior as an undocumented assumption in this phase.


## Partial implementation record

Wolf loads the existing death clip, stops its AI on death, restores its warning material, plays the death sound and remains on the ground after the one-shot animation. Headless checks cover direct lethal damage and death during the warning; airborne death, damage-over-time death, reset, audio playback and live visuals need further verification.

Wolf now selects eligible local actors in the `wolf_target_actors` group, preferring a nearby visible actor at initial selection and retaining a living target. Fire Mage direct-hit handling passes the actual actor for Wolf damage. A headless two-actor fixture checked initial selection, downed-target replacement and a second actor's damage alert. Further target-loss, ghost, all damage sources and visual scenarios remain unverified. Network authority is not implemented.

**Not yet implemented:** automatic graph/surface generation, reusable route execution, robust blocked-edge recovery, the second test map and profiling. The existing arena-specific route and 2.5-second jump retry remain. Existing Fireball QA reported resource-leak warnings at shutdown. No live visual playtest was performed during this implementation.
