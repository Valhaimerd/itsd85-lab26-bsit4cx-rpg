extends SceneTree
func _initialize(): run.call_deferred()
func run():
 var a=load("res://tests/fixtures/set1_mobs_mechanics.tscn").instantiate()
 root.add_child(a)
 current_scene=a
 await process_frame
 a._switch_map()
 a._select_monster(2)
 var w=a.monster_owner
 a.player.mode="ghost"
 w.global_position=Vector2(1216,508)
 w.velocity=Vector2.ZERO
 for i in range(15): await physics_frame
 a.player.body.global_position=Vector2(1216,638)
 a.player.body.velocity=Vector2.ZERO
 a.player.mode="alive"
 w.target_chosen=false
 w.cooldown=30
 for i in range(160): await physics_frame
 if w.global_position.y < 600:
  push_error("Treant failed to drop into map 2 pit: %s" % w.global_position)
  quit(1); return
 a.player.body.global_position=Vector2(1216,508)
 a.player.body.velocity=Vector2.ZERO
 for i in range(220): await physics_frame
 if w.global_position.y > 540:
  push_error("Treant failed to return above map 2 pit: %s" % w.global_position)
  quit(1); return
 print("TREANT_MAP2_PIT_DROP_JUMP_OK")
 a.queue_free()
 await process_frame
 quit()
