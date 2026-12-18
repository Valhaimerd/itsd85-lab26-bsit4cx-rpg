extends SceneTree
func _initialize(): run.call_deferred()
func run():
 var a=load("res://tests/fixtures/set1_mobs_mechanics.tscn").instantiate()
 root.add_child(a)
 current_scene=a
 await process_frame
 var w=a.monster_owner
 a.player.body.global_position=Vector2(740,512)
 w.global_position=Vector2(620,512)
 w.velocity=Vector2.ZERO
 for i in range(2): await physics_frame
 print("inside state=",w.state," elapsed=",w.elapsed," gap=",a.player.body.global_position.x-w.global_position.x)
 for i in range(18):
  a.player.body.global_position.x+=2
  await physics_frame
 print("moving state=",w.state," elapsed=",w.elapsed," gap=",a.player.body.global_position.x-w.global_position.x)
 if w.state != "attack": push_error("warning did not complete while player moved"); quit(1); return
 a.queue_free()
 await process_frame
 quit()
