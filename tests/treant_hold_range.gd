extends SceneTree
func _initialize(): run.call_deferred()
func run():
 var a=load("res://tests/fixtures/set1_mobs_mechanics.tscn").instantiate()
 root.add_child(a)
 current_scene=a
 await process_frame
 a._select_monster(2)
 var t=a.monster_owner
 a.player.stop_preview()
 a.player.body.position=Vector2(650,512)
 t.position=Vector2(620,512)
 t.cooldown=10.0
 for i in range(90): await physics_frame
 var gap=absf(a.player.body.position.x-t.position.x)
 if absf(gap - 30.0) > 1.0:
  push_error("Treant moved during cooldown: %s" % gap); quit(1); return
 print("TREANT_HOLD_RANGE_OK gap=",gap)
 a.queue_free()
 await process_frame
 quit()
