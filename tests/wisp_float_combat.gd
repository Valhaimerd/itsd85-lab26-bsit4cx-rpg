extends SceneTree
func _initialize(): run.call_deferred()
func fail(s): push_error(s); quit(1)
func run():
 var a=load("res://tests/fixtures/set1_mobs_mechanics.tscn").instantiate()
 root.add_child(a)
 current_scene=a
 await process_frame
 a._select_monster(4)
 var w=a.monster_owner
 if absf(w.move_speed - 95.0)>0.001: fail("Wisp movement speed incorrect"); return
 a.player.stop_preview()
 a.player.mode="ghost"
 w.position=Vector2(600,512)
 a.player.body.position=Vector2(800,512)
 for i in range(15): await physics_frame
 a.player.mode="alive"
 w.facing=1
 var base=w.position.y
 var saw_attack=false
 for i in range(65):
  await physics_frame
  if w.state == "attack": saw_attack=true
 var rise=base-w.position.y
 var hurt=w.get_node("WolfHurtbox").get_child(0)
 if hurt.shape.size != Vector2(40,40) or hurt.position.y >= -26: fail("Wisp core hitbox incorrect"); return
 print("WISP_RISE=",rise," state=",w.state," hp=",a.player.test_health)
 if rise<85 or rise>97 or not saw_attack: fail("Wisp float or attack failed"); return
 a.player.mode="ghost"
 for i in range(90): await physics_frame
 if absf(w.position.y-base)>4 or w.floating: fail("Wisp failed to descend %s" % w.position); return
 print("WISP_FLOAT_ATTACK_DESCEND_OK")
 a.queue_free()
 await process_frame
 quit()
