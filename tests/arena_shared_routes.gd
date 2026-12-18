extends SceneTree
func _initialize(): run.call_deferred()
func run():
 var a=load("res://tests/fixtures/set1_mobs_mechanics.tscn").instantiate()
 root.add_child(a); current_scene=a
 await physics_frame
 for map in [0,1]:
  if map==1: a._switch_map(); await physics_frame
  var graph=a.platform_routes
  var route=graph.find_route(Vector2(2.5*128,512),Vector2(23.5*128,512))
  if route.is_empty(): push_error("shared route disconnected map %d" % map); quit(1); return
  for index in [0,1,2,3,4,5,6,7,8,9]:
   a._select_monster(index)
   if a.monster_owner.routes != graph: push_error("monster not sharing graph"); quit(1); return
  print("SHARED_ROUTE_MAP ",map+1," POINTS ",route.size())
 a.queue_free(); await process_frame; quit()

