extends SceneTree
func _initialize(): run.call_deferred()
func fail(message): push_error(message); quit(1)
func run():
 var a=load("res://tests/fixtures/set1_mobs_mechanics.tscn").instantiate()
 root.add_child(a)
 current_scene=a
 await process_frame
 a._select_monster(2)
 var t=a.monster_owner
 a.player.stop_preview()
 a.player.body.position=Vector2(650,512)
 t.position=Vector2(620,512)
 t.facing=1
 var cues=[]
 t.audio.cue_played.connect(func(cue): cues.append(cue))
 if not t._inside_bite_trigger(t.global_position + Vector2(66,-42),1.0) or t._inside_bite_trigger(t.global_position + Vector2(67,-42),1.0):
  fail("Treant trigger bounds incorrect"); return
 var origin=t.position.x
 var warning_seen=false
 var attack_origin=INF
 var moved_during_attack=false
 for i in range(90):
  await physics_frame
  if t.state == "warning": warning_seen=true
  if t.state == "attack":
   if attack_origin == INF: attack_origin=t.position.x
   elif absf(t.position.x-attack_origin)>1: moved_during_attack=true
 if not warning_seen or a.player.test_health != 90.0 or cues.count("2_attack") != 1 or cues.count("2_impact") != 1:
  fail("Treant warning/attack/hit failed: hp=%s cues=%s state=%s" % [a.player.test_health,cues,t.state]); return
 if moved_during_attack or t.cooldown<2.0 or t.health != 50:
  fail("Treant moved, cooldown or health incorrect"); return
 print("TREANT_ATTACK_RIGHT_ONCE_OK")
 a._select_monster(2)
 t=a.monster_owner
 a.player.test_health=100.0
 a.player.body.position=Vector2(590,512)
 t.position=Vector2(620,512)
 t.facing=-1
 cues=[]
 t.audio.cue_played.connect(func(cue): cues.append(cue))
 for i in range(85): await physics_frame
 if a.player.test_health != 90.0 or cues.count("2_impact") != 1:
  fail("Treant left attack failed hp=%s cues=%s" % [a.player.test_health,cues]); return
 print("TREANT_ATTACK_LEFT_ONCE_OK")
 t.receive_damage_from(a.player,50.0)
 if t.state != "dead" or cues.count("2_death") != 1:
  fail("Treant death failed"); return
 print("TREANT_DEATH_OK")
 a._select_monster(2)
 if a.monster_owner.health != 50.0: fail("Treant reset health failed"); return
 a.queue_free()
 await process_frame
 quit()
