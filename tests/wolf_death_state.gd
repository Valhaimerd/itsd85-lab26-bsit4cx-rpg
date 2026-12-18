extends SceneTree
func _initialize(): run.call_deferred()
func run():
 var a=load("res://tests/fixtures/set1_mobs_mechanics.tscn").instantiate()
 root.add_child(a)
 current_scene=a
 await process_frame
 var w=a.monster_owner
 w.receive_damage_from(a.player,1000000.0)
 for i in range(80): await physics_frame
 if w.state!="dead" or w.sprite.animation!="death" or w.sprite.is_playing():
  push_error("Wolf death state or animation failed")
  quit(1)
  return
 print("WOLF_DEATH_OK")
 a.queue_free()
 await process_frame
 quit()
