extends SceneTree

const STAGE := preload("res://scenes/stages/ancient_forest/Stage1QA.tscn")
const MANAGER := preload("res://scripts/game_terrain_monsters.gd")
const NAVIGATION := preload("res://scripts/monster_navigation_map.gd")
const ROUTES := preload("res://scripts/stages/ancient_forest/stage1_monster_routes.gd")
const STEP := 1.0 / 60.0

class ControlledRoamNavigator extends "res://scripts/monster_navigator.gd":
    var next_roam_point := Vector2.ZERO

    func roam_points(_radius: float) -> Array:
        return [next_roam_point]

func _initialize() -> void:
    run.call_deferred()

func run() -> void:
    var stage := STAGE.instantiate()
    root.add_child(stage)
    current_scene = stage
    assert(stage.activate_character(2))
    stage.player.body.global_position = Vector2(256, 1280)
    stage.player.process_mode = Node.PROCESS_MODE_DISABLED
    var map := NAVIGATION.new()
    map.set_terrain(stage.get_node("Terrain"))
    await physics_frame
    await physics_frame
    map.mark_ready()
    var routes = ROUTES.build(stage, 140.0)
    for fixture in [
        ["uphill", Vector2(3136, 1003), Vector2(1, -1)],
        ["downhill", Vector2(3148, 1003), Vector2(-1, 1)],
        ["flat", Vector2(3296, 964), Vector2.RIGHT],
    ]:
        if not await check_new_roam_goal(stage, map, routes, fixture[0], fixture[1], fixture[2]):
            quit(1)
            return
    if not await check_ramp_platform_join(stage, map, routes):
        quit(1)
        return
    if not await check_wave_pursuit(stage, map, routes):
        quit(1)
        return
    print("STAGE1_SLOPE_ROAM_OK")
    stage.queue_free()
    await process_frame
    quit()

func check_new_roam_goal(stage: Node, map: RefCounted, routes: RefCounted, label: String, spawn: Vector2, direction: Vector2) -> bool:
    var manager := spawn_monster(stage, map, routes, spawn)
    var wolf: Node = manager.monster_owner
    var original: Node = wolf.navigator
    var profile: Dictionary = original.profile
    var navigator := ControlledRoamNavigator.new()
    wolf.add_child(navigator)
    navigator.configure(wolf, wolf.get_node("CollisionShape2D"), map, profile.ground_speed, profile.air_speed, profile.gravity, profile.jump_impulse)
    wolf.navigator = navigator
    original.free()
    for frame in range(3600):
        if map.prepare_profile(navigator.profile): break
        await physics_frame
    assert(map.prepare_profile(navigator.profile), "Wolf navigation profile should be ready")
    for frame in range(30): await physics_frame
    assert(wolf.is_on_floor() and not wolf._sees_actor(stage.player), label)
    wolf.set_physics_process(false)
    var old_goal := navigator.foot() + 9.0 * direction
    for frame in range(24):
        await physics_frame
        wolf.velocity.y += profile.gravity * STEP
        wolf._navigate_body(STEP, old_goal, 0.6)
        wolf._status_move_and_slide()
    assert(navigator.requested_goal == old_goal and navigator.route_status == "ready" and navigator.route.is_empty(),
        "%s: expected a completed route, got %s with %d steps" % [label, navigator.route_status, navigator.route.size()])

    var start := navigator.foot()
    var new_goal := start + direction.normalized() * 58.0
    assert(old_goal.distance_to(new_goal) < navigator.REPLAN_DISTANCE and absf(old_goal.y - new_goal.y) < navigator.REPLAN_HEIGHT, label)
    assert(map.query_static(navigator.profile, start, new_goal).status == "ready", "%s: the new destination needs a valid generated route" % label)
    navigator.next_roam_point = new_goal
    wolf.roam_time = 0.0
    wolf.set_physics_process(true)
    for frame in range(60): await physics_frame
    assert(wolf.roam_destination == new_goal and navigator.requested_goal == new_goal,
        "%s: a newly chosen roam destination must get a fresh navigation request" % label)
    assert(navigator.foot().distance_to(start) > 8.0 and not wolf.has_last_seen,
        "%s: the wolf should move on its own while the player remains undetected" % label)
    manager.queue_free()
    await process_frame
    return true

func check_ramp_platform_join(stage: Node, map: RefCounted, routes: RefCounted) -> bool:
    # The Wolf's left foot is on ramp (43, 8) while its center is over the next platform.
    var manager := spawn_monster(stage, map, routes, Vector2(5651.3, 1063))
    var wolf: Node = manager.monster_owner
    for frame in range(35): await physics_frame
    var navigator: Node = wolf.navigator
    var support: StaticBody2D = navigator.current_support()
    assert(wolf.is_on_floor() and is_instance_valid(support) and support.name == &"43_8")
    var start: Vector2 = navigator.foot()
    assert(navigator.roam_points(384.0).any(func(point: Vector2): return start.distance_to(point) >= 55.0),
        "A physically supported Wolf should find roam destinations at the ramp-to-platform join")
    wolf.roam_time = 0.0
    for frame in range(120): await physics_frame
    assert(navigator.foot().distance_to(start) > 12.0 and not wolf.has_last_seen,
        "The Wolf should leave the join without detecting the player")
    manager.queue_free()
    await process_frame
    return true

func check_wave_pursuit(stage: Node, map: RefCounted, routes: RefCounted) -> bool:
    for fixture in [
        [1, Vector2(576, 1278), Vector2(4800, 1280)],
        [1, Vector2(7872, 1150), Vector2(960, 1280)],
        [2, Vector2(7872, 1150), Vector2(960, 1280)],
        [4, Vector2(7872, 1150), Vector2(960, 1280)],
        [6, Vector2(7872, 1150), Vector2(960, 1280)],
    ]:
        var species: int = fixture[0]
        var goal: Vector2 = fixture[2]
        stage.player.body.global_position = goal
        var manager := spawn_monster(stage, map, routes, fixture[1], species)
        var monster: Node = manager.monster_owner
        var navigator: Node = monster.navigator
        for frame in range(600):
            if map.prepare_profile(navigator.profile): break
            await physics_frame
        for frame in range(6): await physics_frame
        var start: Vector2 = monster.global_position
        if not monster.is_on_floor() or not monster._roam_hint().is_finite() or monster._sees_actor(stage.player):
            push_error("Species %d should have a map-wide roam hint without seeing the party from %s" % [species, start])
            return false
        var remembered_contact := species == 1 and start.x > goal.x
        if remembered_contact:
            monster._change_target(stage.player, "fixture")
            monster._remember_contact(start)
        if species == 4:
            var blocked := Vector2(start.x, -2800)
            assert(map.query_static(navigator.profile, navigator.foot(), blocked).status == "no_route")
            manager.pursuit_points.append(blocked)
        manager.pursuit_points.append(goal)
        if species == 2:
            navigator.pursuit_destination(manager.pursuit_points, STEP)
            navigator.requested_goal = goal
            navigator._reject({}, "fixture traversal retry")
            if navigator.pursuit_destination(manager.pursuit_points, STEP) != goal:
                push_error("Wave pursuit must let the navigator retry an interrupted route")
                return false
            navigator.cancel_route()
            navigator.requested_goal = goal
            navigator.route_status = "ready"
            navigator.route.assign([{"kind": "walk", "position": navigator.foot() + Vector2(0, 128)}])
            navigator.pursuit_destination(manager.pursuit_points, STEP)
            if goal not in navigator.pursuit_rejected:
                push_error("A projected path below a platform lip must be treated as unreachable")
                return false
            var no_samples: Array[Vector2] = []
            navigator.pursuit_destination(no_samples, STEP)
            navigator.cancel_route()
        for frame in range(90):
            await physics_frame
        if navigator.requested_goal != goal or (monster.global_position.x - start.x) * signf(goal.x - start.x) < 35.0:
            push_error("Species %d did not pursue toward the party from %s, route %s to %s, reached %s" % [
                species, start, navigator.route_status, navigator.requested_goal, monster.global_position])
            return false
        if remembered_contact:
            assert(monster.has_last_seen, "Pursuit must take priority before Boar's contact memory expires")
            for frame in range(330): await physics_frame
            if monster.global_position.x > start.x - 450.0 or monster.global_position.y < start.y + 100.0:
                push_error("Boar did not leave the eastern ledge during pursuit: %s to %s" % [start, monster.global_position])
                return false
        else:
            assert(not monster.target_chosen, "Pursuit must not acquire distant combat targets")
        manager.queue_free()
        await process_frame
    return true

func spawn_monster(stage: Node, map: RefCounted, routes: RefCounted, spawn: Vector2, species := 0) -> Node2D:
    var manager := MANAGER.new()
    manager.stage_world = stage
    manager.navigation_map = map
    manager.platform_routes = routes
    stage.add_child(manager)
    manager.spawn(species, stage.player, true, spawn)
    manager._finish_appearance()
    manager.monster_owner.roam_time = 99.0
    return manager
