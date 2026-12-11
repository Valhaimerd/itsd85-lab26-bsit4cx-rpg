extends SceneTree

const STAGE := preload("res://scenes/stages/ancient_forest/Stage1QA.tscn")
const MANAGER := preload("res://scripts/game_terrain_monsters.gd")
const NAVIGATION := preload("res://scripts/monster_navigation_map.gd")
const ROUTES := preload("res://scripts/stages/ancient_forest/stage1_monster_routes.gd")

func _initialize() -> void:
    run.call_deferred()

func run() -> void:
    var stage := STAGE.instantiate()
    root.add_child(stage)
    current_scene = stage
    assert(stage.activate_character(2))
    var archer = stage.player
    archer.process_mode = Node.PROCESS_MODE_DISABLED
    archer.body.global_position = Vector2(256, 1280)
    var map := NAVIGATION.new()
    map.set_terrain(stage.get_node("Terrain"))
    await physics_frame
    await physics_frame
    map.mark_ready()
    var routes = ROUTES.build(stage, 140.0)
    for species in [1, 2]:
        await check_ramp_pursuit(stage, map, routes, species, [Vector2(3136, 1003)], Vector2(2930, 1166))
        await check_ramp_pursuit(stage, map, routes, species, [Vector2(2380, 1428)], Vector2(2070, 1664))
        await check_ramp_pursuit(stage, map, routes, species, [Vector2(2100, 1634)], Vector2(2390, 1450))
    await check_ramp_pursuit(stage, map, routes, 2, [Vector2(2380, 1428), Vector2(2262, 1500)], Vector2(2070, 1664))
    await check_ramp_pursuit(stage, map, routes, 2, [Vector2(5651.3, 1063)], Vector2(5764, 1152))
    var manager := MANAGER.new()
    manager.stage_world = stage
    manager.navigation_map = map
    manager.platform_routes = ROUTES.build(stage, 140.0)
    stage.add_child(manager)
    manager.spawn(2, archer, true, Vector2(5651.3, 1063))
    manager._finish_appearance()
    var treant = manager.monster_owner
    treant.roam_time = 99.0
    var navigator = treant.navigator
    for _frame in range(1800):
        if map.prepare_profile(navigator.profile):
            break
        await physics_frame
    assert(map.prepare_profile(navigator.profile))
    for _frame in range(24):
        await physics_frame
    assert(treant.is_on_floor() and navigator.current_support().name == &"43_8")
    var start: Vector2 = navigator.foot()
    # Keep the archer outside attack range even after the 28-unit push.
    var target := Vector2(5764, 1152)
    archer.body.global_position = target
    assert(treant._sees_actor(archer))
    assert(map.query_static(navigator.profile, start, target).status == "ready")
    var health: float = treant.health
    archer.archer_arrow_hit(treant, "basic", 1.0, 1.0)
    assert(treant.health < health and treant.last_seen == target)
    var push = treant.get_node("ClassHitKnockback")
    assert(is_equal_approx(push.distance, 28.0), "Archer still applies 14 native pixels of knockback.")
    for frame in range(72):
        await physics_frame
    assert(navigator.route_status != "no_route" and treant.global_position.x - start.x >= 32.0,
        "Treant must continue pursuit across the join after the hit.")
    assert(treant.last_seen == target)
    manager.queue_free()
    await process_frame

    for fixture in [
        [0, "uphill", Vector2(3136, 1003), Vector2(3296, 1024)],
        [0, "downhill", Vector2(3136, 1003), Vector2(2930, 1166)],
        [6, "broad flat profile", Vector2(340, 1260), Vector2(550, 1280)],
        [3, "ranged", Vector2(3136, 1003), Vector2(2930, 1166)],
    ]:
        await check_control(stage, map, routes, fixture)

    stage.queue_free()
    await process_frame
    print("STAGE1_SLOPE_COMBAT_OK")
    quit()

func check_ramp_pursuit(stage: Node2D, map: RefCounted, routes: RefCounted, species: int, spawns: Array, target: Vector2) -> void:
    stage.player.body.global_position = Vector2(256, 1280)
    stage.player.test_health = 10000.0
    var managers: Array[Node2D] = []
    for spawn: Vector2 in spawns:
        var manager := MANAGER.new()
        manager.stage_world = stage
        manager.navigation_map = map
        manager.platform_routes = routes
        stage.add_child(manager)
        manager.spawn(species, stage.player, true, spawn)
        manager._finish_appearance()
        manager.monster_owner.roam_time = 99.0
        managers.append(manager)
        var profile: Dictionary = manager.monster_owner.navigator.profile
        var deadline := Time.get_ticks_msec() + 30000
        while not map.prepare_profile(profile) and Time.get_ticks_msec() < deadline:
            await physics_frame
        assert(map.prepare_profile(profile), "Species %d navigation profile did not build" % species)
    for frame in range(45):
        await physics_frame
    var starts: Array[Vector2] = []
    stage.player.body.global_position = target
    for manager in managers:
        var monster: Node = manager.monster_owner
        assert(monster.is_on_floor())
        starts.append(monster.navigator.foot())
        monster.facing = signf(target.x - monster.global_position.x)
        assert(monster._sees_actor(stage.player))
        var route: Dictionary = map.query_static(monster.navigator.profile, starts.back(), target)
        assert(route.status == "ready", "Species %d cannot find a route from %s to %s" % [species, starts.back(), target])
    for frame in range(150):
        await physics_frame
    for i in managers.size():
        var monster: Node = managers[i].monster_owner
        assert(monster.global_position.distance_to(target) < starts[i].distance_to(target) - 18.0,
            "Species %d failed pursuit from %s to %s" % [species, starts[i], target])
        managers[i].queue_free()
    await process_frame

func check_control(stage: Node2D, map: RefCounted, routes: RefCounted, fixture: Array) -> void:
    var archer = stage.player
    archer.body.global_position = Vector2(6700, 1280)
    var manager := MANAGER.new()
    manager.stage_world = stage
    manager.navigation_map = map
    manager.platform_routes = routes
    stage.add_child(manager)
    manager.spawn(fixture[0], archer, true, fixture[2])
    manager._finish_appearance()
    var monster = manager.monster_owner
    monster.roam_time = 99.0
    for _frame in range(1800):
        if map.prepare_profile(monster.navigator.profile):
            break
        await physics_frame
    assert(map.prepare_profile(monster.navigator.profile))
    for _frame in range(24):
        await physics_frame
    var initial: Vector2 = monster.global_position
    var target: Vector2 = fixture[3]
    archer.body.global_position = target
    assert(monster._sees_actor(archer), fixture[1])
    if fixture[0] == 6:
        var health: float = monster.health
        archer.process_mode = Node.PROCESS_MODE_INHERIT
        archer.set_physics_process(false)
        archer.fire_archer_arrow(Vector2.LEFT, "basic")
        for _frame in range(30):
            if monster.health < health:
                break
            await physics_frame
        archer.process_mode = Node.PROCESS_MODE_DISABLED
        assert(monster.health < health and monster.target == archer, "The real arrow must register on the broad profile.")
    var attacked := false
    for _frame in range(72):
        await physics_frame
        attacked = attacked or monster.state == "attack"
    if fixture[0] == 3:
        assert(attacked and monster.global_position.distance_to(initial) < 8.0, "Ranged attacks keep their intended position.")
    else:
        assert(monster.global_position.distance_to(initial) > 24.0, fixture[1])
    assert(monster.has_last_seen)
    assert(map.query_static(monster.navigator.profile, monster.navigator.foot(), Vector2(-1200, 1280)).status == "no_route")
    manager.queue_free()
    await process_frame
