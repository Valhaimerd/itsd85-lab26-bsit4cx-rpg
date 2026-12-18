extends SceneTree
func _initialize(): run.call_deferred()
func run():
 var a=load("res://tests/fixtures/set1_mobs_mechanics.tscn").instantiate()
 root.add_child(a)
 current_scene=a
 await process_frame
 a._switch_map()
 a._select_monster(1)
 var b=a.monster_owner
 a.player.mode="ghost"
 b.global_position=Vector2(850,512)
 for i in range(10): await physics_frame
 a.player.body.global_position=Vector2(1216,640)
 a.player.body.velocity=Vector2.ZERO
 a.player.mode="alive"
 b.last_seen=Vector2(1216,640)
 b.has_last_seen=true
 b.target=a.player
 b.target_chosen=true
 b.facing=1
 b.cooldown=30
 var flips=0
 var previous=0
 for i in range(500):
  await physics_frame
  var d=signf(b.velocity.x)
  if d != 0 and previous != 0 and d != previous: flips+=1
  if d != 0: previous=d
  if b.global_position.y>600: break
 print("MAP2_BOAR ",b.global_position," flips=",flips)
 if b.global_position.y<600 or flips>3: push_error("boar did not approach and drop safely"); quit(1); return
 a.queue_free()
 await process_frame
 quit()
