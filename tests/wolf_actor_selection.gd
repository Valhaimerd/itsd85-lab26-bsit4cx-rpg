extends SceneTree
func _initialize(): run.call_deferred()
func run():
 var a=load("res://tests/fixtures/set1_mobs_mechanics.tscn").instantiate()
 root.add_child(a)
 current_scene=a
 await process_frame
 var w=a.monster_owner
 var clone=load("res://tests/fixtures/class_qa/FireMageSkillQA.tscn").instantiate()
 a.add_child(clone)
 clone.body.global_position=Vector2(570,512)
 clone.add_to_group("wolf_target_actors")
 a.player.add_to_group("wolf_target_actors")
 a.player.body.global_position=Vector2(800,512)
 w.global_position=Vector2(620,512)
 w.target_chosen=false
 for i in range(3): await physics_frame
 if w.target != clone:
  push_error("Wolf did not select nearer visible living actor")
  quit(1)
  return
 clone.mode="downed"
 for i in range(120):
  if w.target == a.player: break
  await physics_frame
 if w.target != a.player:
  push_error("Wolf did not switch away from downed target after its committed attack")
  quit(1)
  return
 w.set_physics_process(false)
 w.forget_actor(a.player)
 clone.mode="alive"
 clone.body.global_position=Vector2(500,512)
 if not clone._deal_enemy_hit(w, 10.0) or w.target != clone or w.last_seen != Vector2(500,512):
  push_error("Wolf did not record actual damage source")
  quit(1)
  return
 print("WOLF_MULTI_TARGET_OK")
 a.queue_free()
 await process_frame
 quit()
