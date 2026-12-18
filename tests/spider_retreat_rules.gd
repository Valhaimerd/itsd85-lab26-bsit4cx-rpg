extends SceneTree
func _initialize(): run.call_deferred()
func fail(message): push_error(message); quit(1)
func run():
 var a=load("res://tests/fixtures/set1_mobs_mechanics.tscn").instantiate()
 root.add_child(a)
 current_scene=a
 await process_frame
 a._select_monster(3)
 var s=a.monster_owner
 a.player.stop_preview()
 a.player.body.position=Vector2(720,512)
 s.position=Vector2(620,512)
 s.facing=1
 var start=s.position.x
 var warned=false
 for i in range(35):
  await physics_frame
  if s.state == "warning": warned=true
 if not warned or absf(s.position.x-start)>2:
  fail("Spider retreated before warning"); return
 for i in range(70): await physics_frame
 if s.cooldown < 5.0: fail("Spider cooldown incorrect: %s" % s.cooldown); return
 var slow=a.player.get_node("MonsterQASlow")
 slow.apply_slow("spider_web",0.35,2.0)
 var atlas=slow.visual.sprite_frames.get_frame_texture("default",0)
 if atlas.region.position.x != 320 or slow.visual.modulate.a < 0.6:
  fail("Wrong slow visual"); return
 var area=s.get_node("WolfHurtbox")
 if area.get_child_count()!=2 or area.get_node("SpiderHead").shape.size != Vector2(36,44):
  fail("Spider hitbox incorrect"); return
 print("SPIDER_PRIORITY_COOLDOWN_VISUAL_HITBOX_OK")
 a.queue_free()
 await process_frame
 quit()
