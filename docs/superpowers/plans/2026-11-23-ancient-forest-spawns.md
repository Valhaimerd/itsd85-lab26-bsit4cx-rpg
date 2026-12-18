# Ancient Forest Spawn QA Implementation Plan

> **Superseded in part, 23 November 2026:** The user now wants the working stage in `Stage1QA`, with `Stage1QAbackup` as the map-only copy, and 15 total waves: 14 ordinary waves followed by Leshen and regular monsters together. The earlier separate-scene and roster direction below is historical. A revised stage plan is required before implementing; retain the confirmed spawn rules and existing-code references.

> **For implementers:** Use the approved execution workflow. Complete all tasks in this session once the user approves implementation; do not stop at individual milestones. This is a plan, not a claim of completed implementation.

**Goal:** Exercise the selected Ancient Forest point selection, regular-monster appearance and dormant-to-active Leshen sequence on the real stage layout.

**Architecture:** Preserve `Stage1QA` as the map-only scene. Build a separate map-based QA scene with one existing playable fixture, a wave/spawn controller and independent existing monster actors. Extract or adapt the existing QA appearance and Leshen entrance code into reusable functions while retaining Game Terrain QA behavior. Keep scheduling authority separate from local visual presentation so eventual host authority is possible.

**Tech stack:** Godot 4.7.2, GDScript, existing Godot assets and test infrastructure.

**Spec:** [Ancient Forest spawn design](<C:/Users/Valhaimerd/Desktop/resources/stages/Stage 1 - Ancient Forest/ANCIENT-FOREST-SPAWN-DESIGN.md>); read the workspace AGENTS.md, `monster definitions/Monster AI and Combat Integration Playbook.md`, `Monster Godot Integration Guide.md`, the forest monster integration and selected monster designs, and Leshen's integration and encounter records before implementation.

## Global constraints

- Do not modify approved sprite pixels, timing, QA appearance rules or existing Game Terrain QA behavior. Reuse `scripts/game_terrain_monsters.gd` and `scripts/leshen_controlled.gd`; extract actual behavior, not approximations.
- Use the existing Stage1QA layout and 128 scene-unit cell stride. The approved 11 candidate points, their surface types and exact coordinates are in the spec; verify them against the actual map and collision.
- First ordinary spawn immediately; subsequent successful starts at least one second apart. Randomly choose valid points at least 384 scene units from each living player and different from the last successful point. If none exists, keep the enemy pending; spawn when a different point becomes valid and the timer permits, then wait a full second. No catch-up burst or extra active-monster cap.
- Validity includes actual surface, actor clearance and tested reachability. Points are candidates, not guaranteed usable for every species. Do not use QA's smaller-map route graph as the Stage1QA graph.
- The two-second regular-monster appearance and leaves remain the existing Game Terrain QA implementation. One-second start intervals allow appearances and active actors to overlap; no spawn can replace another actor.
- Keep all required scheduled, appearing and living enemies counted. Preserve host-owned decisions online and local authority offline; no unverified multiplayer claim. Stage failure and cancellation must clean pending callbacks and actors without later resurrecting a stopped wave.
- Leshen's dormant first Awaken frame appears darkened at the central summit, untargetable, non-colliding and with no AI, using normal perception. After the final ordinary wave clears and its preparation break ends, play Awaken → Rise → Settle and enable combat only after Settle. Do not fire entrance effects or audio during the dormant period. Existing V2 sheet join/scale concerns remain review-required.
- A separate spawn QA scene may use a provisional player start, small test roster, configurable break duration and debug controls. These are fixture values only; do not silently set stage balance, final roster or player spawn.

## Review focus

- Two players independently block different points, including vertically separated H/I; exactly 384 scene units is eligible.
- Only the last successful point available or all points blocked: wait without advancing; after a different point becomes valid, spawn without a burst.
- A live or materializing monster and a still-pending spawn prevent wave clear; duplicate defeat callbacks decrement once.
- Two appearances overlap without shared tint, particles, target references, AI flags or cleanup.
- Leshen's dormant image respects terrain/perception and has no hitbox, collision, sounds or AI; transition has one visible boss and activates only after Settle.

## Task 1 — Stage surface points and physical validity

**Files:** `scenes/Stage1SpawnQA.tscn` (new map-based QA wrapper), `scripts/stage1_spawn_points.gd` (new), `tests/stage1_spawn_points.gd` (new). This plan reused the map-only `Stage1QA.tscn`. Its live successor is `scenes/stages/Stage1/Stage1QA.tscn`.

- [ ] Define the 11 accepted point IDs A–K and coordinates from the spec, including both H and I at x=6208 with different y values. Keep surface identity explicit for one-way platforms.
- [ ] Write and run a failing test for the exact point positions, supported surface, summit exclusion, per-player circular distance at 383.9/384/384.1 scene units and both H/I distances. Implement the point list and distance filter; run the test until it passes.
- [ ] Validate support, actor-shaped clearance, existing actor collision layers, overlap with existing actors and reachable routes for each selected species. Reuse the actual stage collision and navigation components; build or adapt a stage-specific graph, never the small Game Terrain QA route graph. A point that fails for a species stays ineligible for that species. Test both height levels, slopes, one-way landing/drop-through, narrow spaces, and the largest relevant monsters physically; document invalid or unverified combinations.

## Task 2 — Schedule and wave accounting

**Files:** `scripts/stage1_wave_spawner.gd` (new), `tests/stage1_wave_spawner.gd` (new); a deterministic injected random source and clock or explicit delta may be used for repeatable tests.

**Interface:** The controller accepts a queued roster, candidate point provider, living-player positions, and an actor factory. It exposes the pending/appearing/alive counts and emits one stage-authority spawn request per successful attempt plus one wave-clear event after all required actors are defeated. The last point tracks the last successful spawn, not a rejected attempt.

- [ ] Write failing tests for immediate first spawn, one-second minimum after each success, random eligible selection, distinct consecutive IDs including H/I, all-blocked waiting, last-only waiting, retry on newly valid point, no catch-up after a long wait, and no extra alive cap. Run to confirm failure.
- [ ] Implement the controller using the confirmed rules. Revalidate at commit; keep the queued entry when a transient point is blocked. Surface permanent actor/asset failures; do not silently remove a required enemy. Test wave cancellation, retries, scene exit, duplicate defeat and failure when no player can continue.
- [ ] Verify pending plus appearing plus alive enemies prevent premature clear, exactly one clear is emitted after all required defeats, and all callbacks are invalidated on cancellation. The actual QA roster and break durations are fixture settings and not production defaults.

## Task 3 — Multiple real monsters and appearance

**Files:** `scripts/game_terrain_monsters.gd`, relevant existing monster adapters/navigation, `scripts/stage1_spawn_qa.gd` (new), `tests/game_terrain_appearance.gd` (regression), `tests/stage1_multiple_appearance.gd` (new).

- [ ] Trace `game_terrain_monsters.gd`: its current `spawn()` hardcodes a player-relative location, inherits a single-selection arena and installs a small-map route graph. Add an explicit world-position and stage-route interface or extract the appearance lifecycle into a reusable per-actor component; retain the old QA entry point's existing behavior. Do not reuse a singleton that replaces the prior enemy.
- [ ] Verify a fixture with at least two independent ordinary monsters starting one second apart: appearances overlap, both keep their own frame, leaves, collision, damage/AI locks, lights and cleanup, and a defeat is counted once. Player/monster interactions must use the actual actors and effects, not a mock body. Run existing appearance and monster-selection tests after refactoring.
- [ ] Use one existing player fixture on the real map without duplicating the old terrain. Keep Stage1QA's free-camera map-only scene available; ensure the new QA scene's perception is evaluated relative to the player. Exercise live input, spawn appearance, combat gates and terrain while recording any missing species/pathing support instead of declaring it complete.

## Task 4 — Dormant Leshen and boss transition

**Files:** `scripts/stage1_spawn_qa.gd`, `scripts/stage1_boss_intro.gd` (new if needed), `scripts/leshen_controlled.gd` only if required for compatible lifecycle, `tests/stage1_leshen_dormant.gd` (new).

- [ ] Reuse frame 0 from `res://assets/monsters/leshen/RENDERED_LESHEN_GRAND_ENTRANCE_AWAKEN_V2.png`, cell `Rect2(0,0,192,248)`, and inspect the source controller's Awaken registration, flip and anchor. The nominal summit anchor is (5312,1024); verify alignment rather than treating sprite bounds as a root. The chosen darkening is a provisional render parameter, not a recolor.
- [ ] Write and run a failing test proving the dormant presentation is frozen at frame 0, non-targetable and has no collision, attacks, AI or early entrance sound/particles; it is visible only to an eligible viewer under existing perception/occlusion. Then implement it and verify these checks.
- [ ] After the final ordinary wave clears and its configured preparation break finishes, hand off once to the existing Awaken → Rise → Settle path at the same position. Avoid double rendering, duplicated audio or a frame/anchor jump. Keep combat locked until the existing entrance completion, then enable it once. Test cancellation, repeated events and boss hit rejection before activation; observe the transition in the renderer. Report existing V2 join/scale issues rather than silently repainting or retiming.

## Task 5 — Integrated verification and documentation

- [ ] Run the new point, scheduler, multiple-appearance and dormant-boss tests, `tests/game_terrain_appearance.gd`, the Stage1 map geometry/forest/recess checks, and relevant monster navigation and perception regressions. Record exact commands, failures and resource warnings.
- [ ] Run the actual QA scene in Godot: inspect all 11 surface points and both levels, player exclusion, waiting and recovery, repeated selection, overlapping appearances/leaves, wave accounting and Leshen dormant/entrance behavior. Check the short ledges and nearby monster sizes physically. Validate mobile behavior and performance on a real target device when available; clearly label anything not tested.
- [ ] For multiplayer, verify host-authoritative decisions, client synchronization, retries and disconnects only if existing networking is available; otherwise record the gap and do not claim multiplayer completion. Update the spawn design, forest integration and QA records with actual results, distinguishing fixture values from final decisions.
