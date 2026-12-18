extends SceneTree
func _initialize(): run.call_deferred()
func run():
 var a=load("res://tests/fixtures/set1_mobs_mechanics.tscn").instantiate()
 root.add_child(a)
 current_scene=a
 await process_frame
 a._select_monster(3)
 var s=a.monster_owner
 a.player.stop_preview()
 a.player.mode="ghost"
 s.position=Vector2(896,512)
 for i in range(20): await physics_frame
 a.player.body.position=Vector2(896,640)
 a.player.mode="alive"
 s.cooldown=20
 var max_y=s.position.y
 for i in range(100):
  await physics_frame
  max_y=maxf(max_y,s.position.y)
 if max_y > 520: push_error("Spider dropped despite visible player: %s" % max_y); quit(1); return
 print("SPIDER_VISIBLE_BELOW_STAYS_LEVEL_OK")
 a.player.mode="ghost"
 s.position=Vector2(896,640)
 s.velocity=Vector2.ZERO
 for i in range(20): await physics_frame
 a.player.body.position=Vector2(896,512)
 a.player.body.velocity=Vector2.ZERO
 a.player.mode="alive"
 s.cooldown=0
 var min_y=s.position.y
 for i in range(100):
  await physics_frame
  min_y=minf(min_y,s.position.y)
 if min_y < 630: push_error("Spider jumped despite visible player above: %s" % min_y); quit(1); return
 if a.player.test_health >= 100: push_error("Spider did not shoot visible player above"); quit(1); return
 print("SPIDER_VISIBLE_ABOVE_STAYS_LEVEL_AND_FIRES_OK")
 a.queue_free()
 await process_frame
 quit()
