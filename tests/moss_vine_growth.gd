extends SceneTree
func _initialize(): run.call_deferred()
func run():
 var a=load("res://tests/fixtures/set1_mobs_mechanics.tscn").instantiate()
 root.add_child(a); current_scene=a
 await process_frame
 a._select_monster(8)
 var m=a.monster_owner
 var p=a.player
 p.stop_preview(); m.set_physics_process(false)
 m.position=Vector2(400,512); m.facing=1; m.state="attack"; m.elapsed=0; m._begin_attack()
 m._advance_attack(0.5)
 var fx=a.get_node("MossVine")
 fx.pause(); fx.frame=0
 p.body.global_position=Vector2(m.vine_origin.x+120,512)
 await physics_frame
 m._advance_attack(0.01)
 if p.test_health != 100: push_error("Vine hit before reaching player"); quit(1); return
 fx.frame=3
 m._advance_attack(0.01)
 if p.test_health != 86: push_error("Extended vine missed"); quit(1); return
 print("MOSS_GROWING_VINE_HIT_OK")
 a.queue_free(); await process_frame; quit()
