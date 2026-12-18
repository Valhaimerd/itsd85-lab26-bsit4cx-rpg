extends SceneTree
func _initialize(): run.call_deferred()
func run():
 var a=load("res://tests/fixtures/set1_mobs_mechanics.tscn").instantiate()
 root.add_child(a); current_scene=a
 await process_frame
 a._select_monster(8)
 var m=a.monster_owner
 a.player.mode="ghost"
 m.set_physics_process(false)
 m.state="attack"; m.elapsed=0; m._begin_attack()
 for i in range(32): m._advance_attack(1.0/60.0); await physics_frame
 var fx=a.get_node_or_null("MossVine")
 if not is_instance_valid(fx) or not is_equal_approx(fx.sprite_frames.get_animation_speed("default"),18.0) or m.sprite.frame != 7 or m.sprite.is_playing(): push_error("Vine hold or speed failed"); quit(1); return
 var pos=fx.global_position
 m.global_position.x+=40
 if fx.global_position != pos: push_error("Vine moved with body"); quit(1); return
 for i in range(45): m._advance_attack(1.0/60.0); await physics_frame
 if m.vine_active or not m.sprite.is_playing(): push_error("Vine did not resume body"); quit(1); return
 for i in range(35): m._advance_attack(1.0/60.0); await physics_frame
 if m.state != "idle" or m.cooldown != 3: push_error("Cooldown failed"); quit(1); return
 print("MOSS_VINE_SYNC_OK")
 a.queue_free(); await process_frame; quit()
