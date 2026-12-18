extends SceneTree
func _initialize(): run.call_deferred()
func run():
 var a=load("res://tests/fixtures/set1_mobs_mechanics.tscn").instantiate()
 root.add_child(a)
 current_scene=a
 await process_frame
 a._switch_map()
 a.player.body.global_position=Vector2(12.5*128,508)
 a.player.body.velocity=Vector2.ZERO
 for i in range(30): await physics_frame
 if not a.player.body.is_on_floor(): push_error("bridge floor missing"); quit(1); return
 var body=a.player.body.get_slide_collision(0).get_collider()
 if not a.player._is_drop_platform(body): push_error("bridge not one-way"); quit(1); return
 a.player.last_down_ms=-10000
 Input.action_press("qa_crouch")
 await physics_frame
 Input.action_release("qa_crouch")
 await physics_frame
 Input.action_press("qa_crouch")
 await physics_frame
 Input.action_release("qa_crouch")
 for i in range(45): await physics_frame
 if a.player.body.global_position.y < 570: push_error("bridge drop failed"); quit(1); return
 print("MAP2_BRIDGE_DROP_OK y=",a.player.body.global_position.y)
 a.queue_free()
 await process_frame
 quit()
