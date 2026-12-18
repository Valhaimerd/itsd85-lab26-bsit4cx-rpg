extends SceneTree
func _initialize(): run.call_deferred()
func run():
 var a=load("res://tests/fixtures/set1_mobs_mechanics.tscn").instantiate()
 root.add_child(a)
 current_scene=a
 await process_frame
 a._select_monster(1)
 var b=a.monster_owner
 if not b is CharacterBody2D: push_error("Boar has no AI controller"); quit(1); return
 a.player.body.global_position=Vector2(900,512)
 b.global_position=Vector2(620,512)
 b.facing=1
 var hits=[]
 b.audio.cue_played.connect(func(cue): hits.append(cue))
 for i in range(125): await physics_frame
 if a.player.test_health != 90.0 or hits.count("1_impact") != 1 or hits.count("1_attack") != 1: push_error("Boar charge failed hp=%s cues=%s" % [a.player.test_health,hits]); quit(1); return
 if b.global_position.x < 900: push_error("Boar failed to continue charge"); quit(1); return
 if b.cooldown < 2.0: push_error("Boar cooldown incorrect"); quit(1); return
 print("BOAR_CHARGE_OK hp=",a.player.test_health," pos=",b.position)
 a.queue_free()
 await process_frame
 quit()
