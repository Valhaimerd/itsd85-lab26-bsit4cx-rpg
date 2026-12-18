extends SceneTree
func _initialize(): run.call_deferred()
func run():
 var a=load("res://tests/fixtures/set1_mobs_mechanics.tscn").instantiate()
 root.add_child(a); current_scene=a
 await process_frame
 a._select_monster(6)
 var g=a.monster_owner
 var p=a.player
 p.stop_preview(); p.mode="ghost"
 g.position=Vector2(832,640); p.body.position=Vector2(832,512)
 for i in range(15): await physics_frame
 var bridge: PhysicsBody2D
 for platform in get_nodes_in_group("qa_drop_platform"):
  if absf(platform.global_position.y - 512.5) > 1.0: continue
  var width: float = platform.get_child(0).shape.size.x
  if absf(platform.global_position.x - g.global_position.x) < width * 0.5: bridge=platform
 if not is_instance_valid(bridge): push_error("Missing bridge"); quit(1); return
 g.drop_body=bridge
 g.add_collision_exception_with(bridge)
 p.mode="alive"; g.last_seen=Vector2(832,512); g.has_last_seen=true
 var min_y=640.0
 for i in range(180):
  await physics_frame
  min_y=minf(min_y,g.position.y)
 print("PIT_TEST min_y=",min_y," final=",g.position," floor=",g.is_on_floor())
 if g.position.y > 540: push_error("Cannot exit pit"); quit(1); return
 a.queue_free(); await process_frame; quit()

