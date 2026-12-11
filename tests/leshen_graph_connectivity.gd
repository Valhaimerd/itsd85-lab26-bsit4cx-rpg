extends SceneTree
func _initialize() -> void: run.call_deferred()
func run() -> void:
    var arena = load("res://scenes/qa/monsters/LeshenControlArena.tscn").instantiate()
    root.add_child(arena)
    for map in [0, 1]:
        if map == 1: arena._switch_map()
        var graph = arena.platform_routes.graph
        var ids = graph.get_point_ids()
        for start in ids:
            for destination in ids:
                if start != destination and graph.get_id_path(start, destination).is_empty():
                    push_error("Map %d graph has no route from %s to %s" % [map, start, destination]); quit(1); return
        print("Map ", map + 1, ": ", ids.size(), " graph nodes mutually connected")
    arena.free()
    quit(0)
