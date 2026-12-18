extends SceneTree
func _initialize(): run.call_deferred()
func run():
 var a=load("res://tests/fixtures/set1_mobs_mechanics.tscn").instantiate()
 root.add_child(a)
 current_scene=a
 await process_frame
 var w=a.monster_owner
 a.player.mode="ghost"
 w.position=Vector2(1088,384)
 w.velocity=Vector2.ZERO
 for i in range(8): await physics_frame
 a.player.body.position=Vector2(1490,256)
 a.player.mode="alive"
 w.last_seen=Vector2(1490,256)
 w.has_last_seen=true
 w.lost_time=0.0
 w.search_time=3.0
 w.cooldown=20.0
 w.facing=1
 var reached=false
 for i in range(550):
  await physics_frame
  if w.position.distance_to(Vector2(1490,256)) < 100:
   reached=true
   break
  if i%120 == 0: print("TRACK ",i," pos=",w.position," last=",w.last_seen)
 print("REACHED ",reached," pos=",w.position)
 assert(reached)
 a.queue_free()
 await process_frame
 quit()
