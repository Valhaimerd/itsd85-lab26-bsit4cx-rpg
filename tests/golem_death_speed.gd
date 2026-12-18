extends SceneTree
func _initialize(): run.call_deferred()
func run():
 var a=load("res://tests/fixtures/set1_mobs_mechanics.tscn").instantiate()
 root.add_child(a); current_scene=a
 await process_frame
 a._select_monster(6)
 var g=a.monster_owner
 if g.sprite.speed_scale != 1.0: push_error("Normal speed changed"); quit(1); return
 g.receive_ongoing_test_damage(g.health)
 if g.sprite.animation != "death" or not is_equal_approx(g.sprite.speed_scale,0.5): push_error("Death speed incorrect"); quit(1); return
 a._select_monster(6)
 if a.monster_owner.sprite.speed_scale != 1.0: push_error("Speed not reset"); quit(1); return
 print("GOLEM_DEATH_SPEED_OK")
 a.queue_free(); await process_frame; quit()
