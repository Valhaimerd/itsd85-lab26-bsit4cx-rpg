extends SceneTree
func _initialize(): run.call_deferred()
func run():
 var a=load("res://tests/fixtures/set1_mobs_mechanics.tscn").instantiate()
 root.add_child(a)
 current_scene=a
 await process_frame
 var w=a.monster_owner
 a.player.body.global_position=Vector2(700,512)
 w.global_position=Vector2(620,512)
 for i in range(8): await physics_frame
 if w.state != "warning": push_error("warning not reached"); quit(1); return
 w.receive_damage_from(a.player,1000000)
 if w.state != "dead" or w.sprite.material != null: push_error("death did not clear warning"); quit(1); return
 var hp=a.player.test_health
 for i in range(90): await physics_frame
 if a.player.test_health != hp or w.sprite.animation != "death" or w.sprite.is_playing(): push_error("death attack or animation failure"); quit(1); return
 print("WOLF_WARNING_DEATH_OK")
 a.queue_free()
 await process_frame
 quit()
