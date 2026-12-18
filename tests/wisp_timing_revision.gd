extends SceneTree
func _initialize(): run.call_deferred()
func run():
 var a=load("res://tests/fixtures/set1_mobs_mechanics.tscn").instantiate()
 root.add_child(a)
 current_scene=a
 await process_frame
 a._select_monster(4)
 var w=a.monster_owner
 a.player.stop_preview()
 a.player.body.position=Vector2(950,512)
 w.position=Vector2(600,512)
 w.facing=1
 var saw=false
 for i in range(150):
  await physics_frame
  if w.state=="attack": saw=true
  if saw and w.state=="idle" and w.cooldown>0:
   if absf(w.cooldown-5.0)>0.01: push_error("Cooldown wrong: %s" % w.cooldown); quit(1); return
   print("WISP_FIVE_SECOND_COOLDOWN_OK")
   break
 if not saw or w.cooldown <=0: push_error("No attack/cooldown"); quit(1); return
 var web=load("res://scripts/monster_spider_web.gd").new()
 if not is_equal_approx(web.speed,460.8): push_error("Spider web speed wrong"); quit(1); return
 web.free()
 print("SPIDER_WEB_SPEED_OK")
 a.queue_free()
 await process_frame
 quit()
