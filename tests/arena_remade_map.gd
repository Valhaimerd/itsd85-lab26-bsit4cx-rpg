extends SceneTree
func _initialize(): run.call_deferred()
func run():
 var a=load("res://tests/fixtures/set1_mobs_mechanics.tscn").instantiate()
 root.add_child(a); current_scene=a
 await physics_frame
 for map in [0,1]:
  if map==1: a._switch_map(); await physics_frame
  var bridges=[]
  for child in a.terrain.get_children():
   if child.is_in_group("qa_drop_platform"): bridges.append(child)
  if bridges.size()!=4: push_error("Wrong platform count %d" % bridges.size()); quit(1); return
  var builder=load("res://scripts/terrain_graph_builder.gd").new()
  var graph=builder.build(a.terrain,Vector2(46,42))
  print("MAP ",map+1," generated nodes=",graph.graph.get_point_count()," bridges=",bridges.size())
  if graph.graph.get_point_count()==0: push_error("No generated nodes"); quit(1); return
  a._select_monster(7)
  if a.monster_owner.get_node("CollisionShape2D").shape.size != Vector2(126,126): push_error("wrong big body"); quit(1); return
 print("ARENA_MAP_LAYOUT_CANDIDATES_OK")
 a.queue_free(); await process_frame; quit()
