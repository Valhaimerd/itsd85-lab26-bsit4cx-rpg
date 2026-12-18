extends SceneTree
func _initialize(): run.call_deferred()
func fail(message): push_error(message); quit(1)
func run():
 var a=load("res://tests/fixtures/set1_mobs_mechanics.tscn").instantiate()
 root.add_child(a)
 current_scene=a
 await process_frame
 a._select_monster(2)
 var t=a.monster_owner
 a.player.stop_preview()
 a.player.mode="ghost"
 t.position=Vector2(2220,512)
 t.velocity=Vector2.ZERO
 for i in range(10): await physics_frame
 a.player.body.position=Vector2(2440,384)
 a.player.body.velocity=Vector2.ZERO
 a.player.mode="alive"
 t.last_seen=a.player.body.position
 t.has_last_seen=true
 t.facing=1
 t.cooldown=30
 t.jump_retry=1.0
 var first=-1
 var apex=512.0
 var landed=false
 for i in range(300):
  await physics_frame
  if first<0 and t.velocity.y < -100: first=i
  apex=minf(apex,t.position.y)
  if absf(t.position.y - 384.0) < 2.0 and t.position.x >= 2325.0 and t.is_on_floor(): landed=true; break
 print("TREANT_BLOCK_JUMP first=",first," apex=",apex," pos=",t.position," landed=",landed," speed=",t.move_speed)
 if first<0 or first>120 or not landed or absf(t.move_speed-110.0)>0.01:
  fail("Treant block jump failed"); return
 a.queue_free()
 await process_frame
 quit()
