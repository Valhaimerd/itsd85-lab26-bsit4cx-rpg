extends SceneTree
func _initialize(): run.call_deferred()
func run():
 var a=load("res://tests/fixtures/set1_mobs_mechanics.tscn").instantiate()
 root.add_child(a); current_scene=a
 await process_frame
 a._select_monster(7)
 var t=a.monster_owner
 var p=a.player
 p.stop_preview(); t.position=Vector2(400,512); p.body.position=Vector2(570,512)
 if t.move_speed != 85: push_error("Incorrect speed"); quit(1); return
 var kb=p.get_node("TrollKnockback")
 var initial_x: float=p.body.position.x
 kb.apply_push(1.0,64.0)
 kb.advance(0.1)
 var first: float=p.body.position.x-initial_x
 kb.advance(0.1)
 var second: float=p.body.position.x-initial_x-first
 kb.advance(0.1)
 kb.advance(0.1)
 if first <= second or absf(p.body.position.x-initial_x-64.0)>0.1: push_error("Knockback easing failed"); quit(1); return
 p.body.position.x=initial_x
 var start=p.body.position.x
 for i in range(140): await physics_frame
 if p.test_health != 82 or p.body.position.x < start+100: push_error("Hit/knockback failed hp=%s pos=%s" % [p.test_health,p.body.position]); quit(1); return
 print("TROLL_HIT_KNOCKBACK_OK hp=",p.test_health," moved=",p.body.position.x-start)
 a.queue_free(); await process_frame; quit()

