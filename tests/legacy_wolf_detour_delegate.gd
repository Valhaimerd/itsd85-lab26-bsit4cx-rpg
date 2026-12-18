extends SceneTree
func _initialize(): run.call_deferred()
func run():
 var a=load("res://tests/fixtures/set1_mobs_mechanics.tscn").instantiate()
 root.add_child(a); current_scene=a
 await physics_frame
 var w=a.monster_owner
 var wall=Node2D.new(); var barrier=Node2D.new()
 a.add_child(wall); wall.add_child(barrier)
 w.detour_wall=weakref(barrier); w.detour_stage=7
 if w._run_fire_detour(0.016) or w.detour_wall != null: push_error("Legacy detour completion failed"); quit(1); return
 w.detour_wall=weakref(barrier); w.detour_stage=0; w.detour_side=-1
 w.position=Vector2(1088,512)
 if not w._run_fire_detour(0.016) or w.detour_stage != 1: push_error("Legacy waypoint failed"); quit(1); return
 print("LEGACY_DETOUR_DELEGATION_OK")
 a.queue_free(); await process_frame; quit()
