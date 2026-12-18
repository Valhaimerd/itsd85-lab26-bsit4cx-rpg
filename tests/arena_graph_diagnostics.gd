extends SceneTree
func _initialize(): run.call_deferred()
func run():
 var a=load("res://tests/fixtures/set1_mobs_mechanics.tscn").instantiate()
 root.add_child(a); current_scene=a
 await physics_frame
 for map in [0,1]:
  if map==1: a._switch_map(); await physics_frame
  var builder=load("res://scripts/terrain_graph_builder.gd").new()
  for size in [Vector2(46,42),Vector2(116,116)]:
   var graph=builder.build(a.terrain,size)
   var path=graph.find_route(Vector2(2.5*128,512),Vector2(23.5*128,512))
   print("MAP ",map+1," BODY ",size," CROSS_MAP_POINTS ",path.size())
 a.queue_free(); await process_frame; quit()
