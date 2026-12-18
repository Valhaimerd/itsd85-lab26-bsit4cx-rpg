extends SceneTree
func _initialize(): run.call_deferred()
func run():
 var a=load("res://tests/fixtures/set1_mobs_mechanics.tscn").instantiate()
 root.add_child(a)
 current_scene=a
 await process_frame
 a._select_monster(6)
 var g=a.monster_owner
 var p=a.player
 if g.get_node("CollisionShape2D").shape.size != Vector2(116,116) or g.TRIGGER_RADIUS != 50.0: push_error("Golem geometry incorrect"); quit(1); return
 g._golem_impact()
 var effect: AnimatedSprite2D
 for child in a.get_children():
  if child is AnimatedSprite2D and child.get_meta("monster_effect_owner",0) == g.get_instance_id(): effect=child
 if not is_instance_valid(effect) or not is_equal_approx(effect.scale.x, 3.125) or not is_equal_approx(effect.global_position.y + 32.0 * effect.scale.y, g.global_position.y + 8.0): push_error("Impact alignment incorrect"); quit(1); return
 effect.queue_free()
 p.stop_preview()
 g.position=Vector2(500,512)
 p.body.position=Vector2(620,512)
 for i in range(80): await physics_frame
 if p.test_health != 78.0: push_error("Golem attack did not hit: %s" % p.test_health); quit(1); return
 var stun=p.get_node("MonsterQAStun")
 if stun.remaining<=0: push_error("Missing stun"); quit(1); return
 print("GOLEM_HIT_AND_STUN_OK hp=",p.test_health," stun=",stun.remaining)
 a.queue_free()
 await process_frame
 quit()

