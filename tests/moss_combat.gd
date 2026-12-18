extends SceneTree
func _initialize(): run.call_deferred()
func run():
 var a=load("res://tests/fixtures/set1_mobs_mechanics.tscn").instantiate()
 root.add_child(a); current_scene=a
 await process_frame
 a._select_monster(8)
 var m=a.monster_owner
 var p=a.player
 p.stop_preview(); m.position=Vector2(400,512); p.body.position=Vector2(570,512)
 for i in range(75): await physics_frame
 if p.test_health != 86: push_error("Moss hit missing hp=%s state=%s" % [p.test_health,m.state]); quit(1); return
 if p.get_node("MossRoot").remaining <= 0: push_error("root missing"); quit(1); return
 print("MOSS_HIT_ROOT_OK")
 a.queue_free(); await process_frame; quit()

