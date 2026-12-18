extends SceneTree
func _initialize(): run.call_deferred()
func run():
 var a=load("res://tests/fixtures/set1_mobs_mechanics.tscn").instantiate()
 root.add_child(a); current_scene=a
 await process_frame
 var p=a.player
 var status=p.get_node("MossRoot")
 status.apply_root()
 if not is_equal_approx(status.remaining,2.0): push_error("Root duration must be two seconds"); quit(1); return
 Input.action_press("qa_right")
 var start=p.body.global_position.x
 for i in range(20): await physics_frame
 if absf(p.body.global_position.x-start)>1: push_error("Root did not stop movement"); quit(1); return
 for i in range(110): await physics_frame
 if status.remaining>0 or status.immunity<=0: push_error("Root immunity missing"); quit(1); return
 status.apply_root()
 if status.remaining>0: push_error("Immunity failed"); quit(1); return
 Input.action_release("qa_right")
 print("MOSS_ROOT_MOVE_IMMUNITY_OK")
 a.queue_free(); await process_frame; quit()
