extends SceneTree
func _initialize(): run.call_deferred()
func run():
 var a=load("res://tests/fixtures/set1_mobs_mechanics.tscn").instantiate()
 root.add_child(a)
 current_scene=a
 await process_frame
 a._select_monster(1)
 var b=a.monster_owner
 a.player.body.global_position=Vector2(900,512)
 b.global_position=Vector2(620,512)
 b.facing=1
 for i in range(10): await physics_frame
 if b.state != "warning": push_error("warning missing"); quit(1); return
 a.player.body.global_position=Vector2(300,512)
 for i in range(90): await physics_frame
 if a.player.test_health != 100: push_error("charge hit escaped player"); quit(1); return
 print("BOAR_MISS_OK")
 a.queue_free()
 await process_frame
 quit()

