extends SceneTree
func _initialize(): run.call_deferred()
func run():
 var a=load("res://tests/fixtures/set1_mobs_mechanics.tscn").instantiate()
 root.add_child(a)
 current_scene=a
 await process_frame
 a._switch_map()
 await physics_frame
 var builder=load("res://scripts/terrain_graph_builder.gd").new()
 for size in [Vector2(46,42),Vector2(80,56)]:
  var g=builder.build(a.terrain,size)
  var down=g.find_route(Vector2(1664,512),Vector2(1664,640))
  var up=g.find_route(Vector2(1664,640),Vector2(1664,512))
  if not down.any(func(edge): return edge.kind == "drop") or not up.any(func(edge): return edge.kind == "jump"):
   push_error("vertical platform links missing for %s" % size); quit(1); return
  var across=g.find_route(Vector2(1456,512),Vector2(1840,512))
  if across.is_empty(): push_error("walk links missing for %s" % size); quit(1); return
  for edge in across:
   if edge.kind!="walk": push_error("unexpected walk transition"); quit(1); return
 print("TERRAIN_GRAPH_WALK_VERTICAL_BOTH_PROFILES_OK")
 a.queue_free()
 await process_frame
 quit()
