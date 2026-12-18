extends SceneTree
var impacts := 0
func _initialize(): run.call_deferred()
func run():
 var a=load("res://tests/fixtures/set1_mobs_mechanics.tscn").instantiate()
 root.add_child(a); current_scene=a
 await process_frame
 a._select_monster(9)
 var g=a.monster_owner
 var p=a.player
 p.stop_preview(); p.body.position=Vector2(2000,512)
 g.set_physics_process(false)
 g.audio.cue_played.connect(func(cue): if cue=="9_impact": impacts+=1)
 g.state="attack"; g.elapsed=0; g._begin_attack()
 for i in range(50): g._advance_attack(0.016); await physics_frame
 if impacts != 0 or p.test_health != 100 or g.cooldown != 1.0: push_error("miss/cooldown failed"); quit(1); return
 g.receive_ongoing_test_damage(g.health)
 if g.state != "dead": push_error("death failed"); quit(1); return
 a._switch_map()
 if a.selected_monster != 9 or a.monster_owner.health != 25: push_error("reset failed"); quit(1); return
 print("GOBLIN_MISS_DEATH_MAP_RESET_OK")
 a.queue_free(); await process_frame; quit()
