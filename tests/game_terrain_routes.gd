extends SceneTree
func _initialize(): run.call_deferred()
func run():
    var scene = load("res://scenes/qa/combat/GameTerrainQA.tscn").instantiate()
    scene.initial_class = 0
    root.add_child(scene)
    await process_frame
    scene.select_monster(0)
    var map = scene.navigation_map
    var navigator = scene.monster_manager.monster_owner.navigator
    assert(navigator.navigation == map)
    while not map.prepare_profile(navigator.profile): await physics_frame
    for endpoints in [[Vector2(704, 432), Vector2(832, 560)], [Vector2(832, 560), Vector2(704, 432)]]:
        var route: Dictionary = map.query_static(navigator.profile, endpoints[0], endpoints[1])
        assert(route.status == "ready" and route.goal_position.distance_to(endpoints[1]) < 12.0)
    assert(scene.active.get_node("SoftPlatform").is_in_group("qa_drop_platform"))
    var generation: int = map.generation
    scene.switch_class(1)
    assert(map.generation > generation and not map.ready)
    while not map.ready: await physics_frame
    assert(map.support_data_count == 2 and navigator.navigation == map)
    print("Terrain graph bridge and pit links passed")
    scene.free()
    quit()
