extends SceneTree
func _initialize(): run.call_deferred()
func run():
 var s=load("res://tests/fixtures/set1_mobs_mechanics.tscn").instantiate()
 root.add_child(s)
 current_scene=s
 await process_frame
 var w=s.monster_owner
 s.player.body.global_position=Vector2(700,512)
 w.global_position=Vector2(620,512)
 var sounds=[]
 w.audio.cue_played.connect(func(cue): sounds.append(cue))
 var peak := 0.0
 for i in range(8):
  await physics_frame
  if w.warning_material:
   var strength = w.warning_material.get_shader_parameter("strength")
   if strength is float: peak = maxf(peak, strength)
 assert(peak >= 0.25, "Attack warning is too faint")
 assert(w.state == "warning")
 assert(w.sprite.material == w.warning_material)
 var origin=w.global_position.x
 var hp=s.player.test_health
 s.player.body.global_position=Vector2(320,512)
 for i in range(8): await physics_frame
 assert(w.state=="warning" and abs(w.global_position.x-origin)<2 and s.player.test_health==hp)
 for i in range(10): await physics_frame
 assert(w.state=="attack" and w.facing==1)
 assert(w.sprite.material==null and sounds.count("0_attack")==1)
 for i in range(40): await physics_frame
 assert(s.player.test_health==hp and not sounds.has("0_impact"))
 print("WOLF_WARNING_MISS_OK")
 s.queue_free()
 await process_frame
 quit()
