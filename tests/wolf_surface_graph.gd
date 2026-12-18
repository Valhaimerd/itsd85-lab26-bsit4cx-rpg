extends SceneTree
func _initialize(): run.call_deferred()
func run():
 var arena=load("res://tests/fixtures/set1_mobs_mechanics.tscn").instantiate()
 root.add_child(arena)
 current_scene=arena
 await process_frame
 var routes=arena.platform_routes
 assert(not routes.find_route(Vector2(1664,384),Vector2(1984,384)).is_empty(), "Mountain unreachable in graph")
 assert(not routes.find_route(Vector2(1088,384),Vector2(1200,256)).is_empty(), "Upper block unreachable in graph")
 print("WOLF_SURFACE_GRAPH_OK")
 arena.queue_free()
 await process_frame
 quit()
