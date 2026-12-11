extends SceneTree

class FixtureRoutes extends RefCounted:
    var ready := true
    var generation := 1
    var obstacle_revision := 0
    var step: Dictionary

    func query(_profile: Dictionary, _start: Vector2, goal: Vector2, _blocked: Dictionary = {}) -> Dictionary:
        var status := "ready" if step.position.is_equal_approx(goal) else "no_route"
        return {"status": status, "steps": [step] if status == "ready" else []}

    func query_static(profile: Dictionary, start: Vector2, goal: Vector2) -> Dictionary:
        return query(profile, start, goal)

    func step_clear(_profile: Dictionary, _step: Dictionary) -> bool:
        return true

func _initialize() -> void:
    run.call_deferred()

func floor_at(host: Node2D, center: Vector2, size: Vector2, one_way: bool) -> StaticBody2D:
    var surface := StaticBody2D.new()
    var collision := CollisionShape2D.new()
    var rectangle := RectangleShape2D.new()
    rectangle.size = size
    collision.shape = rectangle
    collision.one_way_collision = one_way
    surface.add_child(collision)
    host.add_child(surface)
    surface.position = center
    if one_way: surface.add_to_group("qa_drop_platform")
    return surface

func run() -> void:
    var script := load("res://scripts/monster_navigator.gd") as Script
    if script == null:
        push_error("Shared monster navigator is missing")
        quit(1)
        return
    var world := Node2D.new()
    root.add_child(world)
    var ground := floor_at(world, Vector2(260, 266), Vector2(420, 20), false)
    var platform := floor_at(world, Vector2(260, 132), Vector2(180, 8), true)
    var lower := Vector2(260, 256)
    var upper := Vector2(298, 128)
    var body := CharacterBody2D.new()
    body.collision_layer = 0
    body.collision_mask = 1
    var collider := CollisionShape2D.new()
    var shape := RectangleShape2D.new()
    shape.size = Vector2(46, 42)
    collider.shape = shape
    collider.position.y = -21.0
    body.add_child(collider)
    world.add_child(body)
    body.position = lower - Vector2(0, 3)
    var routes := FixtureRoutes.new()
    var nav = script.new()
    body.add_child(nav)
    nav.set_physics_process(false)
    var impulse := -sqrt(2.0 * 1400.0 * 140.0)
    nav.configure(body, collider, routes, 120.0, 120.0, 1400.0, impulse)
    for frame in range(8):
        await physics_frame
        body.velocity.y += 1400.0 / 60.0
        body.move_and_slide()
    assert(body.is_on_floor())
    routes.step = {"start": lower, "position": upper, "kind": "jump", "from_support": weakref(ground),
        "to_support": weakref(platform), "launch_x": 74.0, "launch_y": impulse, "duration": 0.7, "edge": Vector2i(0, 1)}
    for frame in range(6):
        await physics_frame
        assert(nav.steer(1.0 / 60.0, upper, 0.5).is_zero_approx(), "A slow must reject a jump beyond its effective reach")
    assert(not nav.committed() and body.is_on_floor())
    var jumped := false
    for frame in range(120):
        await physics_frame
        body.velocity.y += 1400.0 / 60.0
        var command: Vector2 = nav.steer(1.0 / 60.0, upper)
        body.velocity.x = command.x
        if command.y != 0.0:
            assert(is_equal_approx(command.y, impulse))
            jumped = true
            body.velocity.y = command.y
        body.move_and_slide()
        nav.observe_motion(1.0 / 60.0)
        if jumped and body.is_on_floor() and body.position.distance_to(upper) < 2.0: break
    assert(jumped and body.is_on_floor() and body.position.distance_to(upper) < 2.0, "Navigator must land on the planned one-way")
    lower.x = upper.x
    routes.step = {"start": upper, "position": lower, "kind": "drop", "from_support": weakref(platform),
        "to_support": weakref(ground), "launch_x": 0.0, "launch_y": 35.0, "duration": 0.5, "edge": Vector2i(1, 0)}
    for frame in range(120):
        await physics_frame
        body.velocity.y += 1400.0 / 60.0
        var command: Vector2 = nav.steer(1.0 / 60.0, lower)
        body.velocity.x = command.x
        if command.y == 35.0:
            body.velocity.y = command.y
            assert(platform in body.get_collision_exceptions())
            nav.cancel_route()
        body.move_and_slide()
        nav.observe_motion(1.0 / 60.0)
        if body.is_on_floor() and body.position.distance_to(lower) < 2.0: break
    assert(body.position.distance_to(lower) < 2.0 and platform not in body.get_collision_exceptions(), "Interrupted drop must clear safely")
    print("MONSTER_NAVIGATOR_JUMP_DROP_OK")
    world.queue_free()
    await process_frame
    await interrupted_jump(script)
    for fixture in [[1.0, "jump"], [-1.0, "jump"], [1.0, "pause"], [-1.0, "remove"], [1.0, "wait"], [1.0, "retarget"], [1.0, "detour"]]:
        if not await direct_walk_wall(script, fixture[0], fixture[1]):
            quit(1)
            return
    print("MONSTER_NAVIGATOR_SHORT_WALL_OK")
    await wall_recovery(script)
    quit()

func interrupted_jump(script: Script) -> void:
    var world := Node2D.new()
    root.add_child(world)
    var ground := floor_at(world, Vector2(260, 266), Vector2(420, 20), false)
    var platform := floor_at(world, Vector2(278, 132), Vector2(120, 8), true)
    var wrong_platform := floor_at(world, Vector2(278, 144), Vector2(120, 8), true)
    var actor := CharacterBody2D.new()
    actor.collision_layer = 0
    actor.collision_mask = 1
    var collider := CollisionShape2D.new()
    var shape := RectangleShape2D.new()
    shape.size = Vector2(46, 42)
    collider.shape = shape
    collider.position.y = -21.0
    actor.add_child(collider)
    world.add_child(actor)
    var takeoff := Vector2(180, 256)
    var landing := Vector2(230, 128)
    actor.position = takeoff - Vector2(0, 3)
    var routes := FixtureRoutes.new()
    var navigator = script.new()
    actor.add_child(navigator)
    navigator.set_physics_process(false)
    var impulse := -sqrt(2.0 * 1400.0 * 140.0)
    var dt := 1.0 / 60.0
    navigator.configure(actor, collider, routes, 120.0, 120.0, 1400.0, impulse)
    routes.step = {"start": takeoff, "position": landing, "kind": "jump", "from_support": weakref(ground),
        "to_support": weakref(platform), "launch_x": 100.0, "launch_y": impulse, "duration": 0.53, "edge": Vector2i(0, 1)}
    for frame in range(20):
        await physics_frame
        advance(actor, navigator, dt, landing)
        if navigator.committed(): break
    assert(navigator.committed(), "The jump must be committed before the interruption")
    for frame in range(90):
        await physics_frame
        advance(actor, navigator, dt, landing, 0.0)
        if not navigator.committed() and actor.is_on_floor(): break
    assert(actor.is_on_floor() and actor.position.distance_to(takeoff) < 3.0,
        "The interrupted jump must settle on the original floor")
    assert(navigator.blocked_edges.is_empty() and navigator.retry_movement_scale > 0.0,
        "A temporary interruption must keep the viable edge available")
    for frame in range(120):
        await physics_frame
        advance(actor, navigator, dt, landing)
        if actor.is_on_floor() and actor.position.distance_to(landing) < 3.0: break
    assert(actor.is_on_floor() and navigator.current_support() == platform and navigator.last_failure.is_empty(),
        "The same goal must recover after movement permission returns")
    navigator.cancel_route()
    actor.position = takeoff - Vector2(0, 3)
    actor.velocity = Vector2.ZERO
    var wrong_landing := landing + Vector2(0, 12)
    routes.step = routes.step.duplicate()
    routes.step.position = wrong_landing
    routes.step.to_support = weakref(wrong_platform)
    for frame in range(120):
        await physics_frame
        advance(actor, navigator, dt, wrong_landing)
        if navigator.last_failure == "missed landing support": break
    assert(navigator.current_support() == platform and navigator.last_failure == "missed landing support",
        "A nearby higher one-way platform cannot satisfy the intended landing")
    print("MONSTER_NAVIGATOR_INTERRUPTION_AND_LANDING_OK")
    world.queue_free()
    await process_frame

func direct_walk_wall(script: Script, direction: float, outcome: String) -> bool:
    var world := Node2D.new()
    root.add_child(world)
    floor_at(world, Vector2(260, 266), Vector2(420, 20), false)
    var start := Vector2(210 if direction > 0.0 else 310, 256)
    var goal := start + Vector2(62.0 * direction, 0)
    if outcome == "detour":
        floor_at(world, Vector2(168, 166), Vector2(116, 8), true)
        floor_at(world, Vector2(240, 80), Vector2(220, 8), true)
    var actor := CharacterBody2D.new()
    actor.collision_layer = 0
    actor.collision_mask = 1 | 32
    actor.position = start - Vector2(0, 3)
    var collider := CollisionShape2D.new()
    var shape := RectangleShape2D.new()
    shape.size = Vector2(46, 42)
    collider.shape = shape
    collider.position.y = -21.0
    actor.add_child(collider)
    world.add_child(actor)
    var map = preload("res://scripts/monster_navigation_map.gd").new()
    map.set_terrain(world)
    var navigator = script.new()
    actor.add_child(navigator)
    navigator.set_physics_process(false)
    var dt := 1.0 / 60.0
    navigator.configure(actor, collider, map, 120.0, 120.0, 1400.0, -sqrt(2.0 * 1400.0 * 140.0))
    for frame in range(10):
        await physics_frame
        advance(actor, navigator, dt, start)
    map.mark_ready()
    map.query_static(navigator.profile, navigator.foot(), start)
    await physics_frame
    advance(actor, navigator, dt, start)
    if navigator.route_status != "arrived" or not navigator.route.is_empty():
        push_error("Direct-wall %s fixture needs an exhausted route, got %s" % [outcome, navigator.route_status])
        return false
    var direct_jump := outcome not in ["wait", "retarget", "detour"]
    var height := 32.0 if direct_jump else 160.0
    var wall := floor_at(world, start + Vector2(31.0 * direction, -height * 0.5), Vector2(8, height), false)
    wall.collision_layer = 32
    wall.add_to_group("monster_navigation_obstacle")
    var first_jump := -1
    var jump_count := 0
    var committed := false
    var found_detour := false
    for frame in range(300 if outcome == "detour" else 90):
        await physics_frame
        advance(actor, navigator, dt, goal)
        if navigator.committed() and not committed:
            if first_jump < 0: first_jump = frame
            jump_count += 1
        committed = navigator.committed()
        if navigator.detour_requested and navigator.route_status == "ready":
            found_detour = true
        if frame == 4:
            var legal: bool = not map.wall_jump(navigator.profile, navigator.foot(), goal).is_empty()
            if legal != direct_jump or navigator.route_status != "arrived":
                push_error("Direct-wall fixture needs physical contact and an unchanged short-walk route")
                return false
            if outcome == "remove": wall.queue_free()
        if frame == 4 and outcome == "pause":
            for paused_frame in range(12):
                await physics_frame
                advance(actor, navigator, dt, goal, 0.0)
    var waiting: bool = navigator.detour_requested and navigator.route_status == "no_route"
    var beyond := (actor.position.x - start.x) * direction > 57.0 and actor.is_on_floor()
    var timing := first_jump >= (14 if outcome == "pause" else 9) and first_jump <= 18
    var passed := timing and jump_count == 1 and beyond
    if outcome == "remove": passed = jump_count == 0 and beyond
    if outcome == "detour": passed = found_detour and first_jump >= 9 and beyond
    if outcome == "wait":
        passed = jump_count == 0 and waiting and not beyond
        wall.queue_free()
        for frame in range(70):
            await physics_frame
            advance(actor, navigator, dt, goal)
        passed = passed and (actor.position.x - start.x) * direction > 57.0
    if outcome == "retarget":
        var near_goal := start - Vector2(8.0 * direction, 0)
        for frame in range(70):
            await physics_frame
            advance(actor, navigator, dt, near_goal)
        passed = waiting and is_instance_valid(wall) and actor.position.distance_to(near_goal) < 2.0
    passed = passed and map.graph_build_count == 1
    if not passed:
        push_error("Direct-wall %s direction %.0f: jump frame %d, jumps %d, x %.2f, waiting %s" % [outcome, direction, first_jump, jump_count, actor.position.x, waiting])
    elif first_jump >= 0:
        print("Direct-wall %s direction %.0f jumped on frame %d" % [outcome, direction, first_jump])
    world.queue_free()
    await process_frame
    return passed

func wall_recovery(script: Script) -> void:
    var world := Node2D.new()
    root.add_child(world)
    floor_at(world, Vector2(280, 266), Vector2(530, 20), false)
    var first := floor_at(world, Vector2(260, 196), Vector2(48, 120), false)
    var second := floor_at(world, Vector2(365, 196), Vector2(48, 120), false)
    for obstacle in [first, second]:
        obstacle.collision_layer = 32
        obstacle.add_to_group("monster_navigation_obstacle")
    var actor := CharacterBody2D.new()
    actor.collision_layer = 0
    actor.collision_mask = 1 | 32
    var collider := CollisionShape2D.new()
    var shape := RectangleShape2D.new()
    shape.size = Vector2(46, 42)
    collider.shape = shape
    collider.position.y = -21.0
    actor.add_child(collider)
    world.add_child(actor)
    actor.position = Vector2(150, 253)
    var map = preload("res://scripts/monster_navigation_map.gd").new()
    map.set_terrain(world)
    await physics_frame
    await physics_frame
    map.mark_ready()
    var navigator = script.new()
    actor.add_child(navigator)
    navigator.set_physics_process(false)
    var dt := 1.0 / 60.0
    navigator.configure(actor, collider, map, 120.0, 120.0, 1400.0, -sqrt(2.0 * 1400.0 * 140.0))
    for wall in [first, second]:
        var contact_x: float = wall.position.x - 24.0 - 23.0
        var approached := false
        for frame in range(180):
            await physics_frame
            advance(actor, navigator, dt, Vector2(440, 256))
            assert(actor.position.x <= contact_x + 1.0, "Monster must not tunnel or snap through the wall")
            if actor.position.x >= contact_x - 9.0 and navigator.last_failure == "wall at contact":
                approached = true
                break
        assert(approached, "Expected a physical approach and safe wait at each wall")
        wall.queue_free()
        await physics_frame
    for frame in range(180):
        await physics_frame
        advance(actor, navigator, dt, Vector2(440, 256))
        if actor.is_on_floor() and absf(actor.position.x - 440.0) < 4:
            break
    assert(actor.is_on_floor() and absf(actor.position.x - 440.0) < 4, "The final removal must wake the route")
    assert(map.graph_build_count == 1, "Wall changes must reuse the static graph")
    print("MONSTER_NAVIGATOR_TWO_WALLS_OK")
    world.queue_free()
    await process_frame

func advance(actor: CharacterBody2D, navigator: Node, delta: float, destination: Vector2, movement_scale := 1.0) -> void:
    actor.velocity.y += 1400.0 * delta
    var command: Vector2 = navigator.steer(delta, destination, movement_scale)
    actor.velocity.x = command.x * movement_scale
    if command.y != 0.0: actor.velocity.y = command.y
    actor.move_and_slide()
    navigator.observe_motion(delta)


