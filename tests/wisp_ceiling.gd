extends SceneTree
func _initialize(): run.call_deferred()
func run():
 var a=load("res://tests/fixtures/set1_mobs_mechanics.tscn").instantiate()
 root.add_child(a)
 current_scene=a
 await process_frame
 a._select_monster(4)
 var w=a.monster_owner
 a.player.stop_preview()
 a.player.mode="ghost"
 w.position=Vector2(600,512)
 var roof=StaticBody2D.new()
 roof.position=Vector2(600,420)
 roof.collision_layer=1
 var c=CollisionShape2D.new()
 var box=RectangleShape2D.new()
 box.size=Vector2(300,20)
 c.shape=box
 roof.add_child(c)
 a.add_child(roof)
 for i in range(15): await physics_frame
 a.player.body.position=Vector2(800,512)
 a.player.mode="alive"
 w.cooldown=30
 w.move_speed=0
 for i in range(70): await physics_frame
 if w.position.y < 481 or w.position.y > 485: push_error("Ceiling clearance failed %s" % w.position); quit(1); return
 print("WISP_CEILING_BLOCK_OK ",w.position)
 a.queue_free()
 await process_frame
 quit()
