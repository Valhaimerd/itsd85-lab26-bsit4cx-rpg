extends SceneTree
func _initialize(): run.call_deferred()
func run():
 var a=load("res://tests/fixtures/set1_mobs_mechanics.tscn").instantiate()
 root.add_child(a)
 current_scene=a
 await process_frame
 await physics_frame
 for n in ["TestEnemy","TestEnemy2","TestAlly"]:
  var f=a.player.get_node(n)
  if f.is_in_group("rogue_test_enemies") or f.process_mode!=Node.PROCESS_MODE_DISABLED:
   push_error("Hidden fixture still active: "+n); quit(1); return
  if f is CollisionObject2D and (f.collision_layer!=0 or f.collision_mask!=0):
   push_error("Hidden fixture still has collision: "+n); quit(1); return
 for n in ["Floor","LeftBoundary","RightBoundary","Elevation","PlatformOne","PlatformTwo","PlatformThree","SoftPlatform"]:
  if a.player.get_node_or_null(n): push_error("Old terrain remains: "+n); quit(1); return
 var enemies=get_nodes_in_group("rogue_test_enemies")
 if enemies.size()!=1 or enemies[0]!=a.monster_owner:
  push_error("Incorrect active enemy group: %s" % enemies); quit(1); return
 a.player._fireball_impact(a.monster_owner.global_position,Vector2.ZERO)
 if a.player.fire_status.size()!=1 or not a.player.fire_status.has(a.monster_owner.get_instance_id()):
  push_error("Fire status did not target only active monster"); quit(1); return
 a._switch_map()
 await process_frame
 if get_nodes_in_group("rogue_test_enemies").size()!=1:
  push_error("Map switch left hidden enemies active"); quit(1); return
 print("ARENA_HIDDEN_FIXTURES_DISABLED_OK")
 a.queue_free()
 await process_frame
 quit()
