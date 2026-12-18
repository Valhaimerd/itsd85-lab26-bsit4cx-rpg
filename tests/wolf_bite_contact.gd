extends SceneTree
func _initialize(): run.call_deferred()
func run():
 var a=load("res://tests/fixtures/set1_mobs_mechanics.tscn").instantiate()
 root.add_child(a)
 current_scene=a
 await process_frame
 var w=a.monster_owner
 a.player.body.global_position=Vector2(700,512)
 w.global_position=Vector2(620,512)
 var sounds=[]
 w.audio.cue_played.connect(func(cue): sounds.append(cue))
 for i in range(75): await physics_frame
 if a.player.test_health != 92.0 or sounds.count("0_impact") != 1 or sounds.count("0_attack") != 1:
  push_error("Expected one hit and impact; hp=%s cues=%s" % [a.player.test_health,sounds]); quit(1); return
 print("WOLF_BITE_CONTACT_ONCE_OK")
 a.queue_free()
 await process_frame
 quit()
