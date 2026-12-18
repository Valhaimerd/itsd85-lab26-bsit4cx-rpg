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
 a.player.body.position=Vector2(950,512)
 s.position=Vector2(600,512)
 s.facing=1
 var cues=[]
 s.audio.cue_played.connect(func(cue): cues.append(cue))
 var shot=false
 for i in range(130):
  await physics_frame
  for child in a.get_children():
   if child.get_script() == preload("res://scripts/monster_spider_web.gd"):
    shot=true
    if s.alive: s.receive_damage_from(a.player,s.health)
  if a.player.test_health<100: break
 if not shot or a.player.test_health!=94 or not a.player.get_node("MonsterQASlow").effects.has("spider_web") or cues.count("3_attack")!=1 or cues.count("3_impact")!=1 or cues.count("3_death")!=1:
  fail("Spider shot/death/slow failed hp=%s cues=%s shot=%s" % [a.player.test_health,cues,shot]); return
 if absf(a.player.get_node("MonsterQASlow").multiplier()-0.65)>0.001: fail("wrong slow"); return
 print("SPIDER_SHOT_DEATH_SLOW_OK")
 for i in range(135): await physics_frame
 if a.player.get_node("MonsterQASlow").multiplier()!=1.0: fail("slow did not expire"); return
 print("SPIDER_SLOW_EXPIRES_OK")
 a.queue_free()
 await process_frame
 quit()
