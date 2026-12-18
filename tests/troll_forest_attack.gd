extends SceneTree
func _initialize(): run.call_deferred()
func run():
 var arena=load("res://tests/fixtures/set1_mobs_mechanics.tscn").instantiate()
 root.add_child(arena); current_scene=arena
 await process_frame
 arena._select_monster(7)
 var troll=arena.monster_owner
 arena.player.mode="ghost"
 troll.set_physics_process(false)
 troll.global_position=Vector2(400,512)
 troll.facing=1
 troll.state="attack"
 troll.elapsed=0
 troll._begin_attack()
 var start=troll.global_position.x
 for i in range(72):
  troll._advance_attack(1.0/60.0)
  if i == 32:
   var fx=troll.sprite.get_node_or_null("TrollCleave")
   if not is_instance_valid(fx): push_error("Cleave not attached"); quit(1); return
  await physics_frame
 if absf(troll.global_position.x-start-60.0)>1.0: push_error("Incorrect attack step %s" % (troll.global_position.x-start)); quit(1); return
 print("TROLL_FOREST_STEP_AND_ATTACHMENT_OK")
 arena.queue_free(); await process_frame; quit()
