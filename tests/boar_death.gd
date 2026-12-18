extends SceneTree
func _initialize(): run.call_deferred()
func run():
 var a=load("res://tests/fixtures/set1_mobs_mechanics.tscn").instantiate()
 root.add_child(a)
 current_scene=a
 await process_frame
 a._select_monster(1)
 var b=a.monster_owner
 a.player.body.global_position=Vector2(750,512)
 b.global_position=Vector2(620,512)
 var peak := 0.0
 for i in range(8):
  await physics_frame
  if b.warning_material:
   var strength = b.warning_material.get_shader_parameter("strength")
   if strength is float: peak = maxf(peak, strength)
 if peak < 0.25: push_error("Boar warning is too faint"); quit(1); return
 if b.state != "warning": push_error("Boar warning missing"); quit(1); return
 b.receive_damage_from(a.player,1000000.0)
 if b.state != "dead" or b.sprite.material != null: push_error("death did not cancel warning"); quit(1); return
 var hp=a.player.test_health
 for i in range(90): await physics_frame
 if a.player.test_health != hp or b.sprite.animation != "death" or b.sprite.is_playing(): push_error("death lifecycle failed"); quit(1); return
 print("BOAR_WARNING_DEATH_OK")
 a.queue_free()
 await process_frame
 quit()
