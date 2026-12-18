extends SceneTree
func _initialize(): run.call_deferred()
func run():
 var arena=load("res://tests/fixtures/set1_mobs_mechanics.tscn").instantiate()
 root.add_child(arena)
 current_scene=arena
 await process_frame
 var wolf=arena.monster_owner
 wolf.set_physics_process(false)
 wolf.global_position=Vector2(620,512)
 assert(wolf._inside_bite_trigger(Vector2(768,416), 1.0))
 assert(not wolf._inside_bite_trigger(Vector2(769,416), 1.0))
 assert(not wolf._inside_bite_trigger(Vector2(620,373), 1.0))
 assert(wolf._inside_bite_trigger(Vector2(472,416), -1.0))
 assert(not wolf._inside_bite_trigger(Vector2(471,416), -1.0))
 assert(wolf._trigger_overlaps(Vector2(928,470), 1.0, -32.0, 288.0, -96.0, 0.0))
 assert(not wolf._trigger_overlaps(Vector2(929,470), 1.0, -32.0, 288.0, -96.0, 0.0))
 assert(wolf._trigger_overlaps(Vector2(312,470), -1.0, -32.0, 288.0, -96.0, 0.0))
 assert(not wolf._trigger_overlaps(Vector2(311,470), -1.0, -32.0, 288.0, -96.0, 0.0))
 arena.player.mode="alive"
 arena.player.body.global_position=Vector2(400,512)
 assert(wolf.receive_damage_from(arena.player,10.0))
 assert(wolf.last_seen == Vector2(400,512))
 arena.player.body.global_position=Vector2(300,512)
 assert(wolf.last_seen == Vector2(400,512))
 assert(not wolf.receive_damage_from(arena.player,0.0))
 arena.player.mode="ghost"
 assert(not wolf.receive_damage_from(arena.player,10.0))
 print("WOLF_BOUNDS_ALERT_OK")
 arena.queue_free()
 await process_frame
 quit()
