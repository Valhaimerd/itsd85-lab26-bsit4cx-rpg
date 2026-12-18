extends SceneTree
func _initialize(): run.call_deferred()
func run():
 var s=load("res://tests/fixtures/set1_mobs_mechanics.tscn").instantiate()
 root.add_child(s)
 current_scene=s
 await process_frame
 var w=s.monster_owner
 w.set_physics_process(false)
 w.global_position=Vector2(620,512)
 s.player.body.global_position=Vector2(350,512)
 s.player.stop_preview()
 var projectile=load("res://scripts/fire_test_effect.gd").new()
 s.player.add_child(projectile)
 projectile.launch(s.player,"fireball",Vector2(350,490),Vector2.RIGHT)
 for i in range(45): await physics_frame
 print("FIREBALL hp=",w.health," alert=",w.last_seen)
 assert(w.health < 35.0)
 assert(w.last_seen == s.player.body.global_position)
 var observed=w.last_seen
 s.player.body.global_position=Vector2(200,512)
 for i in range(90): await physics_frame
 assert(w.last_seen == observed, "Burn ticks must not reveal the attacker's new position")
 s.queue_free()
 await process_frame
 quit()
