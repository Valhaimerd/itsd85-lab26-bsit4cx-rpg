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
 for i in range(10): await physics_frame
 a.player.body.position=Vector2(2500,512)
 a.player.mode="alive"
 w.has_last_seen=false
 w.roaming=true
 w.roam_time=8.0
 w.roam_destination=Vector2(1200,256)
 w.route_clock=0.0
 var reached=false
 for i in range(180):
  await physics_frame
  if w.position.y < 280 and w.position.x > 1160:
   reached=true
   break
 assert(reached, "Roaming failed to use the jump route")
 print("WOLF_ROAM_JUMP_OK")
 a.queue_free()
 await process_frame
 quit()
