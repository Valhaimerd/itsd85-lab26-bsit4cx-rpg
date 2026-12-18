extends SceneTree
func _initialize(): run.call_deferred()
func run():
 var a=load("res://tests/fixtures/set1_mobs_mechanics.tscn").instantiate()
 root.add_child(a)
 current_scene=a
 await process_frame
 a._select_monster(9)
 var g=a.monster_owner
 var p=a.player
 p.stop_preview()
 p.mode="ghost"
 g.position=Vector2(1089,384)
 p.body.position=Vector2(1250,256)
 for i in range(15): await physics_frame
 p.mode="alive"
 g.last_seen=Vector2(1250,256)
 g.has_last_seen=true
 g.search_time=3
 var best=384.0
 for i in range(180):
  await physics_frame
  best=minf(best,g.position.y)
 if best > 270 or g.position.y > 270: push_error("Goblin did not climb block: y=%s x=%s" % [best,g.position.x]); quit(1); return
 print("GOBLIN_BLOCK_JUMP_OK y=",best," x=",g.position.x," final_y=",g.position.y)
 a.queue_free()
 await process_frame
 quit()


