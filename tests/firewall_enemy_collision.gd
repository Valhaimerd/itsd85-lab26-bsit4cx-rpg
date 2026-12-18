extends SceneTree
func _initialize(): run.call_deferred()
func run():
 var a=load("res://tests/fixtures/set1_mobs_mechanics.tscn").instantiate()
 root.add_child(a)
 current_scene=a
 await process_frame
 a._select_monster(1)
 var b=a.monster_owner
 a.player.stop_preview()
 a.player.body.position=Vector2(800,512)
 b.position=Vector2(400,512)
 b.facing=1
 var wall=load("res://scripts/fire_test_effect.gd").new()
 a.player.add_child(wall)
 wall.launch(a.player,"wall",Vector2(520,512))
 for i in range(8): await physics_frame
 b.state="attack"
 b.elapsed=0.0
 b.charge_blocked=false
 b._animation("attack")
 for i in range(80): await physics_frame
 if b.position.x > 457.0 or not b.charge_blocked or b.health >= 50.0:
  push_error("Boar passed wall or did not take contact damage: %s hp %s blocked %s" % [b.position,b.health,b.charge_blocked]); quit(1); return
 if a.player.body.collision_mask & 32:
  push_error("Player movement mask blocks fire wall"); quit(1); return
 print("BOAR_FIREWALL_STOP_DAMAGE_OK ",b.position," hp ",b.health)
 b.position=Vector2(640,512)
 b.velocity=Vector2.ZERO
 b.facing=-1
 b.state="attack"
 b.elapsed=0.0
 b.charge_blocked=false
 a.player.body.position=Vector2(300,512)
 for i in range(80): await physics_frame
 if b.position.x < 583.0 or not b.charge_blocked:
  push_error("Boar passed wall charging left: %s" % b.position); quit(1); return
 print("BOAR_FIREWALL_LEFT_OK ",b.position)
 # Keep the live burn for the cleanup check without taking further contact hits.
 b.global_position=Vector2(820,512)
 b.state="dead"
 a.player.body.position=Vector2(700,512)
 a.player.body.velocity=Vector2.ZERO
 Input.action_press("qa_left")
 for i in range(100): await physics_frame
 Input.action_release("qa_left")
 if a.player.body.position.x >= 480.0:
  push_error("Fire Mage could not cross own wall: %s" % a.player.body.position); quit(1); return
 print("PLAYER_FIREWALL_CROSS_OK ",a.player.body.position)
 if a.player.fire_status.is_empty():
  push_error("Missing burning status before monster switch"); quit(1); return
 a._select_monster(0)
 await process_frame
 a.player._advance_fire_status(0.1)
 await physics_frame
 if not a.player.fire_status.is_empty():
  push_error("Freed target status not removed"); quit(1); return
 print("FREED_TARGET_STATUS_CLEANUP_OK")
 wall.queue_free()
 await process_frame
 if is_instance_valid(wall):
  push_error("Fire wall did not clean up"); quit(1); return
 print("FIREWALL_REMOVAL_OK")
 a.queue_free()
 await process_frame
 quit()
