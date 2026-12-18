extends SceneTree
func _initialize(): run.call_deferred()
func run():
 var a=load("res://tests/fixtures/set1_mobs_mechanics.tscn").instantiate()
 root.add_child(a)
 current_scene=a
 await process_frame
 a._select_monster(1)
 var b=a.monster_owner
 a.player.body.position=Vector2(2600,512)
 b.position=Vector2(300,512)
 b.facing=1
 b.cooldown=30
 for i in range(8): await physics_frame
 b.state="attack"
 b.elapsed=0.0
 b.charge_blocked=false
 b._animation("attack")
 var start=b.position.x
 var charge_start=-1.0
 var charge_end=-1.0
 for i in range(91):
  await physics_frame
  if absf(b.velocity.x)>100 and charge_start<0: charge_start=b.elapsed
  if charge_start>=0 and absf(b.velocity.x)<1 and charge_end<0: charge_end=b.elapsed
 var distance=b.position.x-start
 print("TIMING distance=",distance," start=",charge_start," end=",charge_end)
 if absf(distance-320.0)>2 or absf(charge_start-0.5)>0.04 or absf(charge_end-1.0)>0.04: push_error("charge timing or distance incorrect"); quit(1); return
 a.queue_free()
 await process_frame
 quit()
