extends SceneTree
func _initialize(): run.call_deferred()
func run():
 var a=load("res://tests/fixtures/set1_mobs_mechanics.tscn").instantiate()
 root.add_child(a)
 current_scene=a
 await process_frame
 var w=a.monster_owner
 assert(is_equal_approx(w.SPEED,120.0) and is_equal_approx(w.WARNING_DURATION,0.3))
 a.player.body.position=Vector2(700,512)
 w.position=Vector2(620,512)
 for i in range(30): await physics_frame
 assert(w.state=="attack")
 for i in range(60): await physics_frame
 assert(w.cooldown > 2.5 and w.cooldown <= 3.0)
 print("WOLF_REVISED_TIMING_OK")
 a.queue_free()
 await process_frame
 quit()
