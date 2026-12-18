extends SceneTree
func _initialize(): run.call_deferred()
func run():
 var a=load("res://tests/fixtures/set1_mobs_mechanics.tscn").instantiate()
 root.add_child(a)
 current_scene=a
 await process_frame
 a._select_monster(1)
 var b=a.monster_owner
 a.player.stop_preview()
 a.player.body.position=Vector2(2300,512)
 b.position=Vector2(1710,384)
 b.facing=1
 b.cooldown=30
 for i in range(8): await physics_frame
 b.state="attack"
 b.elapsed=0.0
 b.charge_blocked=false
 b._animation("attack")
 var start=b.position
 var saw_air=false
 var max_speed=0.0
 for i in range(85):
  await physics_frame
  if not b.is_on_floor(): saw_air=true
  max_speed=maxf(max_speed,absf(b.velocity.x))
 var travel=b.position.x-start.x
 print("EDGE travel=",travel," max=",max_speed," air=",saw_air," pos=",b.position)
 if travel<310 or travel>325 or not saw_air or max_speed>641: push_error("edge charge failure"); quit(1); return
 a.queue_free()
 await process_frame
 quit()
