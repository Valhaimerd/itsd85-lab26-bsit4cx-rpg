extends SceneTree
func _initialize(): run.call_deferred()
func run():
 var a=load("res://tests/fixtures/set1_mobs_mechanics.tscn").instantiate()
 root.add_child(a)
 current_scene=a
 await process_frame
 var expected_hp := [35.0, 60.0, 50.0, 30.0, 25.0, 25.0, 180.0, 140.0, 160.0, 25.0]
 var expected_speed := [120.0, 90.0, 110.0, 80.0, 95.0, 150.0, 80.0, 85.0, 85.0, 160.0]
 for index in range(expected_hp.size()):
  a._select_monster(index)
  var enemy=a.monster_owner
  enemy.set_physics_process(false)
  enemy.idle_audio.set_process(false)
  if enemy.health != expected_hp[index] or enemy.move_speed != expected_speed[index]:
   push_error("Monster %d spawned with %.1f HP and %.1f speed, expected %.1f HP and %.1f speed" % [index, enemy.health, enemy.move_speed, expected_hp[index], expected_speed[index]])
   quit(1)
   return
  var sounds=[]
  enemy.audio.cue_played.connect(func(cue): sounds.append(cue))
  seed(12345)
  for i in range(1000):
   enemy.idle_audio._process(1.0)
   if sounds.has("%d_idle" % index): break
  if sounds.count("%d_idle" % index) != 1: push_error("Idle cue failed %s" % index); quit(1); return
  if not enemy.receive_damage_from(a.player, enemy.health - 1.0) or enemy.health != 1.0 or not enemy.alive:
   push_error("Nonlethal damage failed %s" % index); quit(1); return
  if not enemy.receive_damage_from(a.player, 1.0) or enemy.health != 0.0 or enemy.state != "dead":
   push_error("Lethal damage failed %s" % index); quit(1); return
  enemy.receive_ongoing_test_damage(1.0)
  if sounds.count("%d_death" % index) != 1: push_error("Death cue failed %s: %s" % [index,sounds]); quit(1); return
  if index == 0: a._select_monster(1)
  a._select_monster(index)
  if a.monster_owner.health != expected_hp[index] or not a.monster_owner.alive:
   push_error("Monster %d did not respawn with base HP" % index); quit(1); return
  print("MONSTER_HP_SPEED_IDLE_DEATH_OK ",index," ",sounds)
 a.queue_free()
 await process_frame
 quit()
