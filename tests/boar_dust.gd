extends SceneTree
func _initialize(): run.call_deferred()
func run():
 var a=load("res://tests/fixtures/set1_mobs_mechanics.tscn").instantiate()
 root.add_child(a)
 current_scene=a
 await process_frame
 a._select_monster(1)
 var b=a.monster_owner
 a.player.body.position=Vector2(900,512)
 b.position=Vector2(620,512)
 var unique={}
 var start=Vector2.ZERO
 for i in range(95):
  await physics_frame
  for c in a.get_children():
   if c.has_meta("monster_effect_owner") and c.get_meta("monster_effect_owner")==b.get_instance_id():
    if not unique.has(c.get_instance_id()):
     unique[c.get_instance_id()]=true
     start=c.global_position
 if unique.size()!=1 or absf(start.y - (512.0 - 27.0*b.BOAR_SCALE)) > 3.0:
  push_error("dust count or height wrong: %s %s" % [unique.size(),start]); quit(1); return
 print("BOAR_ONE_GROUNDED_DUST_OK ",start)
 a.queue_free()
 await process_frame
 quit()
