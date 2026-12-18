extends SceneTree
func _initialize(): run.call_deferred()
func run():
 var a=load("res://tests/fixtures/set1_mobs_mechanics.tscn").instantiate()
 root.add_child(a); current_scene=a
 await process_frame
 a._select_monster(9)
 var g=a.monster_owner
 var p=a.player
 p.stop_preview(); g.position=Vector2(400,512); p.body.position=Vector2(500,512)
 if g.move_speed != 160 or g.health != 25: push_error("speed or health incorrect"); quit(1); return
 for i in range(85): await physics_frame
 if p.test_health != 94: push_error("Goblin hit incorrect: %s state %s" % [p.test_health,g.state]); quit(1); return
 if g.cooldown <= 0: push_error("Cooldown missing"); quit(1); return
 print("GOBLIN_APPROACH_HIT_COOLDOWN_OK")
 a.queue_free(); await process_frame; quit()

