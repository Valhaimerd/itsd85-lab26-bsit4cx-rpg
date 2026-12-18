extends SceneTree
func _initialize(): run.call_deferred()
func run():
 var s=load("res://tests/fixtures/set1_mobs_mechanics.tscn").instantiate()
 root.add_child(s)
 current_scene=s
 await process_frame
 var w=s.monster_owner
 w.set_physics_process(false)
 s.player.stop_preview()
 w.global_position=Vector2(620,512)
 s.player.body.global_position=Vector2(540,512)
 s.player.facing=1
 s.player._release_daggers(Vector2.RIGHT)
 assert(w.health==40.0)
 assert(w.last_seen==Vector2(540,512))
 s.player.body.global_position=Vector2(540,384)
 s.player._release_daggers(Vector2.RIGHT)
 assert(w.health==40.0)
 print("WOLF_STAFF_DAMAGE_OK")
 s.queue_free()
 await process_frame
 quit()
