extends SceneTree
func _initialize(): run.call_deferred()
func add_wall(a,at,size):
 var wall=StaticBody2D.new()
 wall.collision_layer=1
 wall.position=at
 var c=CollisionShape2D.new()
 var shape=RectangleShape2D.new()
 shape.size=size
 c.shape=shape
 wall.add_child(c)
 a.add_child(wall)
 return wall
func run():
 var a=load("res://tests/fixtures/set1_mobs_mechanics.tscn").instantiate()
 root.add_child(a)
 current_scene=a
 await process_frame
 a._select_monster(3)
 var s=a.monster_owner
 a.player.stop_preview()
 a.player.mode="ghost"
 s.position=Vector2(896,512)
 var wall=add_wall(a,Vector2(836,472),Vector2(20,80))
 for i in range(15): await physics_frame
 a.player.body.position=Vector2(1000,512)
 a.player.mode="alive"
 s.facing=1
 s.cooldown=20
 var max_y=s.position.y
 for i in range(80):
  await physics_frame
  max_y=maxf(max_y,s.position.y)
 if max_y < 600: push_error("Spider failed to drop: %s" % max_y); quit(1); return
 print("SPIDER_BLOCKED_DROP_OK ",max_y)
 wall.queue_free()
 a._select_monster(3)
 s=a.monster_owner
 a.player.mode="ghost"
 s.position=Vector2(500,512)
 wall=add_wall(a,Vector2(440,472),Vector2(20,80))
 var ceiling=add_wall(a,Vector2(500,410),Vector2(140,20))
 for i in range(15): await physics_frame
 a.player.body.position=Vector2(600,512)
 a.player.mode="alive"
 s.facing=1
 s.cooldown=20
 var lowest=512.0
 for i in range(130):
  await physics_frame
  lowest=minf(lowest,s.position.y)
 if lowest < 510: push_error("Spider jumped into blocked ceiling: %s" % lowest); quit(1); return
 print("SPIDER_BLOCKED_CEILING_OK")
 ceiling.queue_free()
 var peak=512.0
 for i in range(80):
  await physics_frame
  peak=minf(peak,s.position.y)
 if peak > 480: push_error("Spider failed to jump after ceiling cleared: %s" % peak); quit(1); return
 print("SPIDER_CLEAR_CEILING_JUMP_OK peak=",peak)
 a.queue_free()
 await process_frame
 quit()
