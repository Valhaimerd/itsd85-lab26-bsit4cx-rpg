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
 a.player.body.position=Vector2(750,512)
 t.position=Vector2(620,512)
 t.facing=1
 var wall=StaticBody2D.new()
 wall.position=Vector2(685,462)
 wall.collision_layer=1
 var c=CollisionShape2D.new()
 var shape=RectangleShape2D.new()
 shape.size=Vector2(20,100)
 c.shape=shape
 wall.add_child(c)
 a.add_child(wall)
 for i in range(10): await physics_frame
 t.state="attack"
 t.elapsed=0
 t._begin_attack()
 for i in range(50): await physics_frame
 if a.player.test_health != 100: fail("Sweep hit through wall"); return
 print("TREANT_SOLID_WALL_BLOCK_OK")
 wall.queue_free()
 await physics_frame
 a.player.mode="ghost"
 t.state="attack"
 t.elapsed=0
 t._begin_attack()
 for i in range(50): await physics_frame
 if a.player.test_health != 100: fail("Sweep hit ghost"); return
 print("TREANT_GHOST_IMMUNE_OK")
 a.queue_free()
 await process_frame
 quit()
