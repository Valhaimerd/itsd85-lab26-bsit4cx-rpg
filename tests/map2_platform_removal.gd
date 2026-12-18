extends SceneTree
func _initialize() -> void: run.call_deferred()
func run() -> void:
    for scene in ["res://tests/fixtures/set1_mobs_mechanics.tscn", "res://scenes/qa/monsters/boss/set1/set1boss.tscn"]:
        var arena = load(scene).instantiate()
        root.add_child(arena)
        var platform_found := false
        for platform in get_nodes_in_group("qa_drop_platform"):
            if is_equal_approx(platform.global_position.x, 2752.0) and is_equal_approx(platform.global_position.y, 384.5): platform_found = true
        if not platform_found or not arena.platform_routes.graph.has_point(121):
            push_error("Map 1 platform was unexpectedly removed"); quit(1); return
        arena._switch_map()
        for platform in get_nodes_in_group("qa_drop_platform"):
            if is_equal_approx(platform.global_position.x, 2752.0) and is_equal_approx(platform.global_position.y, 384.5):
                push_error("Marked platform still exists on map 2"); quit(1); return
        var graph = arena.platform_routes
        if graph.graph.has_point(121) or not graph.graph.are_points_connected(20, 21, false) or not graph.graph.are_points_connected(21, 20, false):
            push_error("Map 2 routes do not match the removed platform"); quit(1); return
        if graph.kinds[Vector2i(20, 21)] != "fall" or graph.kinds[Vector2i(21, 20)] != "jump":
            push_error("Map 2 transition types are incorrect"); quit(1); return
        arena.free()
        await physics_frame
    print("Marked platform removed only on map 2; shared routes updated")
    quit()
