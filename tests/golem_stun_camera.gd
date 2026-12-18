extends SceneTree

func _initialize(): run.call_deferred()

func run():
 var arena = load("res://tests/fixtures/set1_mobs_mechanics.tscn").instantiate()
 root.add_child(arena)
 current_scene = arena
 await process_frame
 var player = arena.player
 player.stop_preview()
 player.body.global_position = Vector2(1200, 512)
 var camera = player.get_node("Camera2D")
 camera.global_position = Vector2(1100, 382)
 var start = player.body.global_position.x
 var camera_start = camera.global_position.x
 var stun = player.get_node("MonsterQAStun")
 stun.apply_stun(1.0)
 for i in range(12): await physics_frame
 if player.body.global_position.x - start < 70.0: push_error("Golem knockback is too slow"); quit(1); return
 if camera.global_position.x <= camera_start + 1.0: push_error("Camera did not follow during stun"); quit(1); return
 for i in range(12): await physics_frame
 if absf(player.body.global_position.x - start - 102.4) > 2.0: push_error("Knockback distance changed"); quit(1); return
 print("GOLEM_STUN_CAMERA_AND_KNOCKBACK_OK")
 arena.queue_free()
 await process_frame
 quit()
