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
 var cues=[]
 w.audio.cue_played.connect(func(cue): cues.append(cue))
 var launched=false
 for i in range(150):
  await physics_frame
  for child in a.get_children():
   if child.get_script()==preload("res://scripts/monster_spider_web.gd"):
    if not launched and (child.remaining > 6.0 or child.remaining < 5.8): push_error("Wisp spark lifetime incorrect"); quit(1); return
    if not launched and not is_equal_approx(child.velocity.length(), 691.2):
     push_error("Wisp spark launched at %.1f units/s instead of 691.2" % child.velocity.length())
     quit(1)
     return
    if absf(child.visual_scale - w.WISP_BASE_SCALE * 1.5 * 1.3)>0.001 or absf(child.visual_scale * child.impact_scale_multiplier - w.WISP_BASE_SCALE * 1.5 * 1.7)>0.001:
     push_error("Wisp projectile or impact scale incorrect"); quit(1); return
    launched=true
    if w.alive: w.receive_damage_from(a.player,w.health)
  if a.player.test_health < 100: break
 if not launched or a.player.test_health!=92 or cues.count("4_attack")!=1 or cues.count("4_impact")!=1 or cues.count("4_death")!=1:
  push_error("Wisp projectile/death cues failed: %s %s" % [a.player.test_health,cues]); quit(1); return
 if a.player.get_node("MonsterQASlow").effects.size()!=0: push_error("Wisp spark caused slow"); quit(1); return
 print("WISP_PROJECTILE_DEATH_AND_SOUND_OK")
 a._select_monster(4)
 if a.monster_owner.health!=25: push_error("Wisp health did not reset"); quit(1); return
 a.queue_free()
 await process_frame
 quit()
