extends SceneTree
func _initialize(): run.call_deferred()
func step(n: int):
 for i in range(n): await physics_frame
func press(action: String):
 Input.action_press(action)
 await physics_frame
 Input.action_release(action)
 await physics_frame
func run():
 var s=load("res://tests/fixtures/set1_mobs_mechanics.tscn").instantiate()
 root.add_child(s)
 current_scene=s
 await process_frame
 var q=s.player
 for i in range(10):
  var previous = s.monster
  s._select_monster(i)
  assert(is_instance_valid(s.monster) and not is_instance_valid(previous))
  assert(s.monster_owner.get_script().resource_path == s.monster_data[i].controller)
 q.body.global_position=Vector2(10.5*128,500)
 q.body.velocity=Vector2.ZERO
 await step(30)
 Input.action_press("qa_right")
 var highest: float = q.body.position.y
 for i in range(220):
  await physics_frame
  highest = minf(highest, q.body.position.y)
 Input.action_release("qa_right")
 assert(highest < 410 and q.body.position.x > 14.5*128 and q.body.position.y > 500)
 print("HILL_TRAVERSAL_OK")
 for x in [6.5*128,9.5*128,16.5*128]:
  var height = 512 if x < 10.0*128 else 384
  q.body.global_position=Vector2(x,height-4)
  q.body.velocity=Vector2.ZERO
  await step(30)
  assert(q.body.is_on_floor())
  var hit=q.body.get_slide_collision(0).get_collider()
  assert(q._is_drop_platform(hit))
  q.last_down_ms=-10000
  await press("qa_crouch")
  await press("qa_crouch")
  await step(40)
  assert(q.body.global_position.y>height+60)
 print("ALL_LEDGES_DROP_OK")
 q.body.global_position=Vector2(384,500)
 q.body.velocity=Vector2.ZERO
 await step(30)
 await press("qa_down")
 await step(100)
 assert(q.mode == "downed")
 await press("qa_ghost")
 await step(30)
 assert(q.mode == "ghost")
 var e=InputEventKey.new()
 e.physical_keycode=KEY_N
 e.pressed=true
 Input.parse_input_event(e)
 await step(3)
 assert(q.mode == "alive")
 print("STATE_CONTROLS_OK")
 s.queue_free()
 await process_frame
 quit()
