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
 m.position=Vector2(400,512); m.facing=1
 p.body.position=Vector2(460,512)
 await physics_frame
 m.state="attack"; m.elapsed=0; m._begin_attack()
 for i in range(55): m._advance_attack(1.0/60.0); await physics_frame
 if p.test_health != 86 or p.get_node("MossRoot").remaining <= 0: push_error("Hand hit/root missing %s" % p.test_health); quit(1); return
 for i in range(10): m._advance_attack(1.0/60.0); await physics_frame
 if p.test_health != 86: push_error("Hand and vine hit twice"); quit(1); return
 if m.get_node("CollisionShape2D").shape.size != Vector2(126,126): push_error("Incorrect body shape"); quit(1); return
 print("MOSS_HAND_SHARED_HIT_OK")
 a.queue_free(); await process_frame; quit()
