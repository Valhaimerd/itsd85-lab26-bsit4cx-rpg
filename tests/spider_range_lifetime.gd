extends SceneTree
func _initialize(): run.call_deferred()
func run():
 var a=load("res://tests/fixtures/set1_mobs_mechanics.tscn").instantiate()
 root.add_child(a)
 current_scene=a
 await process_frame
 a._select_monster(3)
 var s=a.monster_owner
 s.set_physics_process(false)
 s.position=Vector2(1000,512)
 var origin=s.global_position
 if not s._inside_bite_trigger(origin+Vector2(660,0),1.0) or s._inside_bite_trigger(origin+Vector2(661,0),1.0):
  push_error("horizontal trigger edge failed"); quit(1); return
 # Detection extends six cells to the nearest edge of the player's hurtbox.
 var vertical_edge: float = 6 * s.CELL + s.target.collision.shape.size.y * s.target.collision.global_scale.y * 0.5
 if not s._inside_bite_trigger(origin+Vector2(0,-vertical_edge),1.0) or s._inside_bite_trigger(origin+Vector2(0,-vertical_edge-1),1.0):
  push_error("vertical trigger extent failed"); quit(1); return
 if not s._inside_bite_trigger(origin+Vector2(-660,0),-1.0) or s._inside_bite_trigger(origin+Vector2(-661,0),-1.0):
  push_error("mirrored trigger edge failed"); quit(1); return
 print("SPIDER_EXPANDED_TRIGGER_OK")
 var w=load("res://scripts/monster_spider_web.gd").new()
 a.add_child(w)
 w.launch(Vector2(0,-1000),Vector2.RIGHT,s)
 w.set_physics_process(false)
 for i in range(79): w._physics_process(0.1)
 if w.is_queued_for_deletion(): push_error("web expired too early"); quit(1); return
 for i in range(2): w._physics_process(0.1)
 if not w.is_queued_for_deletion(): push_error("web exceeded lifetime"); quit(1); return
 print("SPIDER_WEB_EIGHT_SECONDS_OK")
 a.queue_free()
 await process_frame
 quit()
