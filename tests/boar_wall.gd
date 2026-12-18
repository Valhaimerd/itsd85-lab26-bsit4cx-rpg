extends SceneTree
func _initialize(): run.call_deferred()
func run():
 var a=load("res://tests/fixtures/set1_mobs_mechanics.tscn").instantiate()
 root.add_child(a)
 current_scene=a
 await process_frame
 a._select_monster(1)
 var b=a.monster_owner
 a.player.body.global_position=Vector2(1500,512)
 b.global_position=Vector2(1100,512)
 b.facing=1
 var wall=StaticBody2D.new()
 wall.collision_layer=1
 wall.position=Vector2(1200,462)
 var collider=CollisionShape2D.new()
 var shape=RectangleShape2D.new()
 shape.size=Vector2(40,100)
 collider.shape=shape
 wall.add_child(collider)
 a.add_child(wall)
 await physics_frame
 b.state="attack"
 b.elapsed=0.35
 b.charge_hits.clear()
 b.charge_blocked=false
 b._animation("attack")
 for i in range(60): await physics_frame
 if b.global_position.x>1145 or a.player.test_health!=100: push_error("charge clipped wall or hit through it"); quit(1); return
 print("BOAR_WALL_OK ",b.global_position)
 a.queue_free()
 await process_frame
 quit()
