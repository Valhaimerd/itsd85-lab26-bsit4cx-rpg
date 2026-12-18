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
 var shapes=m.get_node("WolfHurtbox").get_children()
 if shapes.size() != 2 or shapes[0].shape.size != Vector2(36,26) or shapes[1].shape.size != Vector2(16,16): fail("mushroom hitbox shapes incorrect"); return
 if m.BURST_RADIUS != 64.0 or m.BURST_CENTER != Vector2(0,-64): fail("burst geometry incorrect"); return
 m._burst_effect()
 var burst: AnimatedSprite2D
 for node in a.get_children():
  if node is AnimatedSprite2D and node.get_meta("monster_effect_owner", 0) == m.get_instance_id(): burst=node
 if not is_instance_valid(burst) or burst.global_position != m.global_position + m.BURST_CENTER or not is_equal_approx(burst.scale.x, 2.0): fail("burst visual geometry incorrect"); return
 burst.queue_free()
 p.stop_preview()
 p.body.position=Vector2(600,512)
 m.position=Vector2(400,512)
 for i in range(120): await physics_frame
 var gap=p.collision.global_position.x-m.get_node("CollisionShape2D").global_position.x-38.0
 if absf(m.move_speed-150.0)>0.01 or gap < 14.0 or gap > 24.0 or m.state != "idle": fail("approach/gap %s state %s" % [gap,m.state]); return
 if m.sprite.is_playing(): fail("waiting sprite did not freeze"); return
 p.body.position.x = m.position.x + 35.0
 for i in range(3): await physics_frame
 if m.state != "attack": fail("contact failed %s" % m.state); return
 if not m.sprite.is_playing(): fail("attack animation did not resume"); return
 for i in range(85): await physics_frame
 if p.test_health != 91.0 or m.cooldown < 7.0: fail("spore hit/cooldown hp %s cd %s" % [p.test_health,m.cooldown]); return
 p.body.position.x += 250
 for i in range(200): await physics_frame
 if p.test_health != 88.0: fail("poison ticks hp %s" % p.test_health); return
 var poison=p.get_node("MonsterQAPoison")
 poison.apply_poison()
 poison.apply_poison()
 p.mode="ghost"
 poison._physics_process(0.1)
 p.mode="alive"
 poison._physics_process(1.0)
 if p.test_health != 88.0: fail("poison ghost cleanup"); return
 print("MUSHROOM_APPROACH_CONTACT_DAMAGE_POISON_COOLDOWN_OK")
 a.queue_free()
 await process_frame
 quit()
