extends SceneTree
func _initialize(): run.call_deferred()
func run():
 var a=load("res://tests/fixtures/set1_mobs_mechanics.tscn").instantiate()
 root.add_child(a); current_scene=a
 await process_frame
 for index in [7,8]:
  a._select_monster(index)
  var m=a.monster_owner
  m.receive_ongoing_test_damage(m.health)
  if m.sprite.animation != "death" or not is_equal_approx(m.sprite.speed_scale,0.5): push_error("Death playback failed for %d" % index); quit(1); return
 print("TROLL_MOSS_DEATH_SPEED_OK")
 a.queue_free(); await process_frame; quit()
