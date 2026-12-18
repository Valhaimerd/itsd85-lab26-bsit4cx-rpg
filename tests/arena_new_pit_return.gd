extends SceneTree
func _initialize(): run.call_deferred()
func run():
 var a=load("res://tests/fixtures/set1_mobs_mechanics.tscn").instantiate()
 root.add_child(a); current_scene=a
 await process_frame
 for map in [0,1]:
  if map==1: a._switch_map(); await physics_frame
  var x=6.5*128 if map==0 else 12.5*128
  for idx in [0,6,7,8]:
   a._select_monster(idx)
   var m=a.monster_owner
   a.player.mode="ghost"
   m.position=Vector2(x,640)
   a.player.body.position=Vector2(x,512)
   var platform: PhysicsBody2D
   for node in a.terrain.get_children():
    if node.is_in_group("qa_drop_platform") and absf(node.position.y-512.5)<1:
     var s=node.get_child(0).shape
     if absf(node.position.x-x) < s.size.x*0.5: platform=node
   if not is_instance_valid(platform): push_error("bridge missing"); quit(1); return
   m.drop_body=platform; m.add_collision_exception_with(platform)
   for i in range(15): await physics_frame
   a.player.mode="alive"; m.has_last_seen=true; m.last_seen=Vector2(x,512)
   for i in range(160): await physics_frame
   print("MAP ",map," MONSTER ",idx," FINAL ",m.position)
   if m.position.y > 530: push_error("Pit escape failed map %d monster %d" % [map,idx]); quit(1); return
 print("ARENA_PIT_RETURN_OK")
 a.queue_free(); await process_frame; quit()
