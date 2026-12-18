extends SceneTree
func _initialize(): run.call_deferred()
func run():
 var a=load("res://tests/fixtures/set1_mobs_mechanics.tscn").instantiate()
 root.add_child(a)
 current_scene=a
 await process_frame
 var w=a.monster_owner
 w.set_physics_process(false)
 a.player.set_physics_process(false)
 w.global_position=Vector2(620,512)
 w._animation("attack")
 for direction in [-1.0,1.0]:
  w.facing=direction
  var mouth=w._bite_hitbox()
  a.player.body.global_position=Vector2(mouth.get_center().x,512)
  if not w._bite_overlaps_target(): push_error("bite did not overlap"); quit(1); return
  a.player.body.global_position=Vector2(mouth.get_center().x+direction*100,512)
  if w._bite_overlaps_target(): push_error("bite hit distant target"); quit(1); return
  a.player.body.global_position=Vector2(mouth.get_center().x,384)
  if w._bite_overlaps_target(): push_error("bite hit above target"); quit(1); return
 print("WOLF_MOUTH_OVERLAP_OK")
 a.queue_free()
 await process_frame
 quit()
