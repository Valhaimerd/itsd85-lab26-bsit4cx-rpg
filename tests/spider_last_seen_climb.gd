extends SceneTree
func _initialize(): run.call_deferred()
func run():
 var a=load("res://tests/fixtures/set1_mobs_mechanics.tscn").instantiate()
 root.add_child(a)
 current_scene=a
 await process_frame
 a._select_monster(3)
 var b=a.monster_owner
 a.player.stop_preview()
 a.player.mode="ghost"
 b.position=Vector2(2032,512)
 b.velocity=Vector2.ZERO
 for i in range(10): await physics_frame
 var last_seen_goal := Vector2(2096,384)
 a.player.body.position=Vector2(1776,512)
 a.player.body.velocity=Vector2.ZERO
 a.player.mode="alive"
 a.player.untargetable_left=20.0
 b.last_seen=last_seen_goal
 b.has_last_seen=true
 b.facing=1
 b.cooldown=30
 b.jump_retry=1.0
 var first_jump=-1
 var climbed=false
 for i in range(240):
  await physics_frame
  if first_jump<0 and b.velocity.y < -100: first_jump=i
  if absf(b.position.y - 384.0) < 2.0 and b.position.x >= 1920.0 and b.is_on_floor(): climbed=true; break
 print("SPIDER_LAST_SEEN_CLIMB=",climbed," pos=",b.position," jump_frame=",first_jump)
 if first_jump<0 or first_jump>120: push_error("jump took longer than two seconds"); quit(1); return
 if not climbed or b.last_seen != last_seen_goal: push_error("Spider did not follow its last seen position"); quit(1); return
 a.queue_free()
 await process_frame
 quit()


