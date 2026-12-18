extends SceneTree
func _initialize(): run.call_deferred()
func run():
 var a=load("res://tests/fixtures/set1_mobs_mechanics.tscn").instantiate()
 root.add_child(a)
 current_scene=a
 await process_frame
 var p=a.player
 if p.collision.shape.size != Vector2(40,90): push_error("wrong arena standing shape"); quit(1); return
 p._set_crouch_shape(true)
 if p.collision.shape.size != Vector2(40,45): push_error("wrong arena crouch shape"); quit(1); return
 p._set_crouch_shape(false)
 if p.collision.shape.size != Vector2(40,90): push_error("shape lost after crouch"); quit(1); return
 if p.body.collision_mask != 1: push_error("entity collision unexpectedly enabled"); quit(1); return
 a._switch_map()
 for step in range(3): await physics_frame
 if a.player.collision.shape.size != Vector2(40,90): push_error("shape lost on map change"); quit(1); return
 print("ARENA_MAGE_BODY_OK")
 a.queue_free()
 await process_frame
 quit()
