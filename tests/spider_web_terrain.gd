extends SceneTree
func _initialize(): run.call_deferred()
func run():
 var a=load("res://tests/fixtures/set1_mobs_mechanics.tscn").instantiate()
 root.add_child(a)
 current_scene=a
 await process_frame
 a._select_monster(3)
 var s=a.monster_owner
 s.set_physics_process(false)
 a.player.stop_preview()
 a.player.body.position=Vector2(850,512)
 var wall=StaticBody2D.new()
 wall.collision_layer=1
 wall.position=Vector2(700,472)
 var shape=RectangleShape2D.new()
 shape.size=Vector2(20,80)
 var c=CollisionShape2D.new()
 c.shape=shape
 wall.add_child(c)
 a.add_child(wall)
 await physics_frame
 var web=load("res://scripts/monster_spider_web.gd").new()
 a.add_child(web)
 web.launch(Vector2(600,470),Vector2.RIGHT,s)
 for i in range(50): await physics_frame
 if is_instance_valid(web) or a.player.test_health != 100:
  push_error("Web crossed solid wall or did not despawn"); quit(1); return
 print("SPIDER_WEB_SOLID_WALL_OK")
 wall.add_to_group("qa_drop_platform")
 var second=load("res://scripts/monster_spider_web.gd").new()
 a.add_child(second)
 second.launch(Vector2(600,470),Vector2.RIGHT,s)
 for i in range(55): await physics_frame
 if a.player.test_health != 94:
  push_error("Web did not pass one-way platform"); quit(1); return
 print("SPIDER_WEB_ONEWAY_OK")
 a.queue_free()
 await process_frame
 quit()
