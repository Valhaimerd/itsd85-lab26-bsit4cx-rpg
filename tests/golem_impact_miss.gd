extends SceneTree
var impacts := 0
func _initialize(): run.call_deferred()
func run():
 var a=load("res://tests/fixtures/set1_mobs_mechanics.tscn").instantiate()
 root.add_child(a)
 current_scene=a
 await process_frame
 a._select_monster(6)
 var g=a.monster_owner
 g.audio.cue_played.connect(func(cue): if cue == "6_impact": impacts += 1)
 a.player.body.position=Vector2(2000,512)
 g.state="attack"
 g.elapsed=0
 g.impact_done=false
 g._advance_attack(0.61)
 g._advance_attack(0.1)
 if impacts != 1 or a.player.test_health != 100: push_error("Miss must play exactly one impact"); quit(1); return
 print("GOLEM_MISS_IMPACT_SOUND_OK")
 a.queue_free()
 await process_frame
 quit()
