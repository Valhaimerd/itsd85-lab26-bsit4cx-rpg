extends SceneTree
func _initialize(): run.call_deferred()
func run():
 var a=load("res://tests/fixtures/set1_mobs_mechanics.tscn").instantiate()
 root.add_child(a)
 current_scene=a
 await process_frame
 var p=a.player
 p.set_physics_process(false)
 a.monster_owner.set_physics_process(false)
 p.body.global_position=Vector2(400,512)
 a.monster_owner.global_position=Vector2(500,512)
 var obstacle=StaticBody2D.new()
 obstacle.collision_layer=1
 var collider=CollisionShape2D.new()
 var shape=RectangleShape2D.new()
 shape.size=Vector2(30,150)
 collider.shape=shape
 obstacle.add_child(collider)
 obstacle.position=Vector2(650,437)
 a.add_child(obstacle)
 await physics_frame
 var hit=p.body.move_and_collide(Vector2(300,0))
 if hit==null or hit.get_collider()!=obstacle: push_error("world collision or entity bypass failed"); quit(1); return
 print("MAGE_SOLID_COLLISION_AND_ENTITY_BYPASS_OK x=",p.body.global_position.x)
 a.queue_free()
 await process_frame
 quit()
