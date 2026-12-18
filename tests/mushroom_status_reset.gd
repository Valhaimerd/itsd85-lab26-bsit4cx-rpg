extends SceneTree
func _initialize(): run.call_deferred()
func fail(s): push_error(s); quit(1)
func run():
 var a=load("res://tests/fixtures/set1_mobs_mechanics.tscn").instantiate()
 root.add_child(a)
 current_scene=a
 await process_frame
 a._select_monster(5)
 var m=a.monster_owner
 var p=a.player
 p.stop_preview()
 m.position=Vector2(1050,384)
 p.body.position=Vector2(1180,384)
 for i in range(10): await physics_frame
 p.body.position=Vector2(1250,320)
 m.global_position=Vector2(1100,384)
 m.state="attack"
 m.elapsed=0.49
 m.burst_hits.clear()
 m.burst_emitted=false
 m._advance_attack(0.02)
 if p.test_health != 100.0: fail("burst passed solid wall"); return
 var poison=p.get_node("MonsterQAPoison")
 poison.apply_poison()
 poison._physics_process(0.5)
 poison.apply_poison()
 for ticks in range(1, 7):
  poison._physics_process(0.49)
  if p.test_health != 101.0 - ticks: fail("poison tick %d was early" % ticks); return
  poison._physics_process(0.01)
  if p.test_health != 100.0 - ticks: fail("poison tick %d missing or exceeded one HP" % ticks); return
 poison._physics_process(1.0)
 if p.test_health != 94.0: fail("poison outlasted its three ticks per stack"); return
 poison.apply_poison()
 poison.apply_poison()
 p.mode="downed"
 poison._physics_process(0.1)
 p.mode="alive"
 poison._physics_process(1.0)
 if p.test_health != 94.0: fail("down state did not clear poison"); return
 m.receive_ongoing_test_damage(m.health)
 if m.state != "dead" or m.alive: fail("death failed"); return
 poison.apply_poison()
 poison.apply_poison()
 a._switch_map()
 a.player.get_node("MonsterQAPoison")._physics_process(1.0)
 if a.selected_monster != 5 or a.monster_owner.health != 25.0 or a.player.test_health != 100.0: fail("map reset failed"); return
 print("MUSHROOM_WALL_STACKING_INTERRUPTION_DEATH_RESET_OK")
 a.queue_free()
 await process_frame
 quit()
