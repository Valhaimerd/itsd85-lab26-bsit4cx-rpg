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
 w.global_position=Vector2(830,508)
 w.velocity=Vector2.ZERO
 for i in range(10): await physics_frame
 a.player.body.global_position=Vector2(960,384)
 a.player.body.velocity=Vector2.ZERO
 a.player.mode="alive"
 w.facing=1
 w.cooldown=30
 var reached=false
 for i in range(300):
  await physics_frame
  if absf(w.global_position.y - 384.0) < 3.0 and w.is_on_floor() and w.global_position.x >= 896.0:
   reached=true
   break
 if not reached: push_error("Treant could not jump to the offset platform: %s" % w.global_position); quit(1); return
 print("TREANT_MAP2_PLATFORM_OK ",w.global_position)
 a.queue_free()
 await process_frame
 quit()
