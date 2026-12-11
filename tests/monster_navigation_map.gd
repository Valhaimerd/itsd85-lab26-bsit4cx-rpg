extends SceneTree

const MAP_SCRIPT := "res://scripts/monster_navigation_map.gd"
const PROFILE := {
    "body_size": Vector2(46, 42), "body_offset": Vector2(0, -21),
    "ground_speed": 115.5, "air_speed": 115.5, "gravity": 1400.0,
    "jump_impulse": -626.099, "collision_mask": 33,
    "floor_max_angle": deg_to_rad(50.0), "floor_snap_length": 8.0,
}

func _initialize() -> void:
    run.call_deferred()

func run() -> void:
    if not ResourceLoader.exists(MAP_SCRIPT):
        fail("map-owned generated navigation is missing")
        return
    var service = load(MAP_SCRIPT).new()
    var terrain := Node2D.new()
    root.add_child(terrain)
    var start_support := block(terrain, Rect2(-160, 80, 160, 40))
    var landing_support := block(terrain, Rect2(72, 60, 150, 60))
    var start := Vector2(-16, 80)
    var destination := Vector2(94, 60)
    service.set_terrain(terrain)
    if service.query(PROFILE, start, destination).status != "pending":
        fail("a map must wait for physics readiness")
        return
    await physics_frame
    service.mark_ready()
    var generation: int = service.generation
    var route: Dictionary = service.query(PROFILE, start, destination)
    var jump := first_step(route, "jump")
    if route.status != "ready" or jump.is_empty() or jump.from_support.get_ref() != start_support or jump.to_support.get_ref() != landing_support:
        fail("offset gap must be reachable with the configured Wolf jump")
        return
    if absf(jump.launch_x) > PROFILE.air_speed + 0.01 or jump.launch_y != PROFILE.jump_impulse:
        fail("jump must store executable launch velocities")
        return
    if not await verify_physics_jump(jump, landing_support): return
    if service.query(PROFILE, start, start).status != "arrived":
        fail("arrival must be distinct from a usable route")
        return
    if service.query(PROFILE, start, Vector2(360, 60)).status != "no_route":
        fail("a target over unsupported ground cannot invent a landing")
        return
    var slow := PROFILE.duplicate()
    slow.air_speed = 37.0
    if service.query(slow, start, destination).status != "no_route":
        fail("low airborne speed cannot cross the offset gap")
        return
    var banned := {}
    for edge: Vector2i in service.debug_graph(PROFILE).transitions:
        if service.debug_graph(PROFILE).transitions[edge].kind == "jump": banned[edge] = true
    if service.query(PROFILE, start, destination, banned).status != "no_route" or service.query(PROFILE, start, destination).status != "ready":
        fail("edge filters must remain local to one actor's query")
        return
    var wall := block(root, Rect2(25, -200, 20, 300), false, 32)
    service.add_obstacle(wall)
    if service.step_clear(PROFILE, jump) or service.query(PROFILE, start, destination).status != "no_route":
        fail("solid wall must invalidate the jump corridor")
        return
    var passthrough := PROFILE.duplicate()
    passthrough.collision_mask = 1
    if service.query(passthrough, start, destination).status != "ready" or service.query_static(PROFILE, start, destination).status != "ready":
        fail("wall filtering must respect collision mask and static eligibility")
        return
    service.remove_obstacle(wall)
    wall.free()
    if service.query(PROFILE, start, destination).status != "ready" or service.generation != generation:
        fail("wall removal must restore routes with the same static generation")
        return
    var builds: int = service.graph_build_count
    var status_profile := PROFILE.duplicate()
    status_profile.current_slow = 0.5
    if service.query(status_profile, start, destination).status != "ready" or service.graph_build_count != builds:
        fail("temporary statuses must reuse the static movement profile")
        return
    block(terrain, Rect2(-170, -120, 400, 145))
    service.set_terrain(terrain)
    await physics_frame
    service.mark_ready()
    if service.generation == generation or service.query(PROFILE, start, destination).status != "no_route":
        fail("solid ceiling must block jump in the replacement graph")
        return
    terrain.queue_free()
    terrain = Node2D.new()
    root.add_child(terrain)
    var bottom := block(terrain, Rect2(-120, 160, 240, 40))
    var middle := block(terrain, Rect2(-120, 80, 240, 1), true)
    var top := block(terrain, Rect2(-120, 0, 240, 1), true)
    service.set_terrain(terrain)
    if service.query(PROFILE, Vector2.ZERO, Vector2(0, 160)).status != "pending":
        fail("replacement map must reject queries before readiness")
        return
    await physics_frame
    service.mark_ready()
    route = service.query(PROFILE, Vector2.ZERO, Vector2(0, 160))
    var drops: Array = route.steps.filter(func(step): return step.kind == "drop")
    if drops.size() != 2 or drops[0].from_support.get_ref() != top or drops[0].to_support.get_ref() != middle or drops[1].to_support.get_ref() != bottom:
        fail("stacked one-way drops must land on first compatible support")
        return
    route = service.query(PROFILE, Vector2(0, 160), Vector2(0, 80))
    if first_step(route, "jump").is_empty():
        fail("one-way platform must allow upward passage")
        return
    terrain.queue_free()
    terrain = Node2D.new()
    root.add_child(terrain)
    block(terrain, Rect2(-160, 80, 160, 40))
    var ramp := StaticBody2D.new()
    terrain.add_child(ramp)
    var polygon := CollisionPolygon2D.new()
    polygon.polygon = PackedVector2Array([Vector2(0, 80), Vector2(80, 0), Vector2(80, 80)])
    ramp.add_child(polygon)
    block(terrain, Rect2(80, 0, 160, 120))
    service.set_terrain(terrain)
    await physics_frame
    service.mark_ready()
    route = service.query(PROFILE, Vector2(-80, 80), Vector2(160, 0))
    if route.status != "ready" or route.steps.any(func(step): return step.kind != "walk"):
        var traveled: Array = route.steps.map(func(step): return "%s %s to %s" % [step.kind, step.start, step.position])
        fail("ramp seams must support a pure walking route: %s %s" % [route.status, traveled])
        return
    if service.reachable_points(PROFILE, Vector2(-80, 80), 160.0, 3).size() != 3:
        fail("reachable roaming points must obey the requested cap")
        return
    terrain.queue_free()
    terrain = Node2D.new()
    root.add_child(terrain)
    var floor_support := block(terrain, Rect2(-160, 80, 350, 40))
    var short_wall := block(root, Rect2(0, 62, 12, 18), false, 32)
    service.set_terrain(terrain)
    await physics_frame
    service.mark_ready()
    service.add_obstacle(short_wall)
    var crossing: Dictionary = service.wall_jump(PROFILE, Vector2(-23.1, 80), Vector2(130, 80))
    if crossing.is_empty() or not service.step_clear(PROFILE, crossing):
        fail("a crossable wall needs a validated contact-first jump")
        return
    if not await verify_physics_jump(crossing, floor_support): return
    var second_wall := block(root, Rect2(42, -20, 12, 100), false, 32)
    service.add_obstacle(second_wall)
    if not service.wall_jump(PROFILE, Vector2(-23.1, 80), Vector2(130, 80)).is_empty():
        fail("a nearby second wall must invalidate the landing")
        return
    if not service.has_method("prepare_profile"):
        fail("map service must support asynchronous profile preparation")
        return
    if service.prepare_profile(PROFILE):
        fail("unbuilt profile should report pending during background preparation")
        return
    if service.query_static(PROFILE, Vector2(-80, 80), Vector2(120, 80)).status != "pending":
        fail("queries cannot see an incompletely prepared graph")
        return
    service.set_terrain(terrain)
    service.mark_ready()
    if service.debug_graph(PROFILE) != null:
        fail("map replacement must discard stale background graphs")
        return
    for i in range(180):
        if service.prepare_profile(PROFILE): break
        await physics_frame
    if service.debug_graph(PROFILE) == null or service.query_static(PROFILE, Vector2(-80, 80), Vector2(120, 80)).status != "ready":
        fail("replacement map must publish its own prepared graph")
        return
    short_wall.queue_free()
    second_wall.queue_free()
    terrain.queue_free()
    terrain = Node2D.new()
    root.add_child(terrain)
    block(terrain, Rect2(-192, 136, 384, 60))
    block(terrain, Rect2(-192, 32, 384, 1), true)
    var detour_wall := block(root, Rect2(-55, 76, 12, 60), false, 32)
    service.set_terrain(terrain)
    await physics_frame
    service.mark_ready()
    service.add_obstacle(detour_wall)
    route = service.query(PROFILE, Vector2(-78.1, 136), Vector2(70, 136))
    if route.status != "ready" or first_step(route, "jump").is_empty() or first_step(route, "drop").is_empty():
        fail("detour must connect the actor to an unblocked route node on its side of a wall")
        return
    detour_wall.queue_free()
    terrain.queue_free()
    terrain = Node2D.new()
    root.add_child(terrain)
    var ledge := block(terrain, Rect2(-160, 60, 160, 40))
    var lower := block(terrain, Rect2(0, 112, 180, 40))
    service.set_terrain(terrain)
    await physics_frame
    service.mark_ready()
    var no_jump := PROFILE.duplicate()
    no_jump.can_jump = false
    var ledge_route: Dictionary = service.query_static(no_jump, Vector2(-32, 60), Vector2(100, 112))
    var fall := first_step(ledge_route, "fall")
    if fall.is_empty() or fall.from_support.get_ref() != ledge or fall.to_support.get_ref() != lower:
        fail("solid ledge route must store its directed fall and support identities")
        return
    if fall.departure_x <= 0.0 or fall.launch_y != 0.0 or fall.ground_x <= 0.0:
        fail("fall must leave the ledge before applying gravity")
        return
    if service.query_static(no_jump, Vector2(100, 112), Vector2(-32, 60)).status != "no_route":
        fail("a directed ledge fall cannot be reused in reverse")
        return
    terrain.queue_free()
    await process_frame
    print("MONSTER_NAVIGATION_MAP_GEOMETRY_OK")
    quit()

func verify_physics_jump(step: Dictionary, expected_support: StaticBody2D) -> bool:
    var actor := CharacterBody2D.new()
    actor.collision_layer = 0
    actor.collision_mask = PROFILE.collision_mask
    actor.floor_max_angle = PROFILE.floor_max_angle
    actor.floor_snap_length = PROFILE.floor_snap_length
    var rectangle := RectangleShape2D.new()
    rectangle.size = PROFILE.body_size
    var collision := CollisionShape2D.new()
    collision.shape = rectangle
    collision.position = PROFILE.body_offset
    actor.add_child(collision)
    root.add_child(actor)
    actor.position = step.start
    var timestep := 1.0 / float(Engine.physics_ticks_per_second)
    for tick in range(100):
        await physics_frame
        actor.velocity.x = step.launch_x if tick * timestep + 0.0001 >= step.get("hold_x_for", 0.0) else 0.0
        if tick == 0: actor.velocity.y = step.launch_y
        else: actor.velocity.y += PROFILE.gravity * timestep
        actor.move_and_slide()
        if actor.is_on_floor() and tick > 1:
            var floor_collider := actor.get_last_slide_collision().get_collider()
            if floor_collider != expected_support or actor.position.distance_to(step.position) > 5.0:
                fail("live jump landed at %s instead of %s" % [actor.position, step.position])
                actor.queue_free()
                return false
            actor.queue_free()
            return true
    actor.queue_free()
    fail("validated jump did not land in Godot physics")
    return false

func first_step(route: Dictionary, kind: String) -> Dictionary:
    for step: Dictionary in route.steps:
        if step.kind == kind:
            return step
    return {}

func block(parent: Node, rect: Rect2, one_way := false, layer := 1) -> StaticBody2D:
    var body := StaticBody2D.new()
    body.collision_layer = layer
    body.collision_mask = 0
    body.position = rect.get_center()
    parent.add_child(body)
    var collision := CollisionShape2D.new()
    var rectangle := RectangleShape2D.new()
    rectangle.size = rect.size
    collision.shape = rectangle
    collision.one_way_collision = one_way
    body.add_child(collision)
    return body

func fail(message: String) -> void:
    push_error(message)
    quit(1)
