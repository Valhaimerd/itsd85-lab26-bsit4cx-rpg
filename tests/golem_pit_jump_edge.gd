extends SceneTree
func _initialize(): run.call_deferred()
func run():
 var a=load("res://tests/fixtures/set1_mobs_mechanics.tscn").instantiate()
 root.add_child(a); current_scene=a
 await process_frame
 a._select_monster(6)
 var g=a.monster_owner
 var p=a.player
 p.stop_preview(); p.mode="ghost"
 g.position=Vector2(850,640); p.body.position=Vector2(1050,512)
 for i in range(15): await physics_frame
 p.mode="alive"; g.last_seen=Vector2(1050,512); g.has_last_seen=true
 var min_y=640.0
 for i in range(180):
  await physics_frame
  min_y=minf(min_y,g.position.y)
 print("PIT_TEST min_y=",min_y," final=",g.position," floor=",g.is_on_floor())
 if g.position.y > 540: push_error("Cannot exit pit"); quit(1); return
 a.queue_free(); await process_frame; quit()

