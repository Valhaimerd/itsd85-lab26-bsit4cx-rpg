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
 a.player.mode="ghost"
 b.position=Vector2(1088,512)
 b.velocity=Vector2.ZERO
 for i in range(10): await physics_frame
 a.player.body.position=Vector2(896,640)
 a.player.body.velocity=Vector2.ZERO
 a.player.mode="alive"
 b.target_chosen=false
 b.facing=-1
 b.cooldown=30
 b.last_seen=Vector2(896,640)
 b.has_last_seen=true
 b.lost_time=0.0
 var previous_sign=0
 var flips=0
 var reached=false
 for i in range(360):
  await physics_frame
  var sign_now=signf(b.velocity.x)
  if sign_now != 0 and previous_sign != 0 and sign_now != previous_sign: flips+=1
  if sign_now != 0: previous_sign=sign_now
  if b.is_on_floor() and absf(b.position.y - 640.0) < 2.0 and absf(b.position.x - 896.0) <= 80.0:
   reached=true
   break
 print("BOAR_PIT pos=",b.position," flips=",flips," seen=",b.has_last_seen)
 if not reached or flips>4: push_error("pit pursuit failed"); quit(1); return
 a.queue_free()
 await process_frame
 quit()
