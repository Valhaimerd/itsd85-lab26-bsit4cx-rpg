extends SceneTree
func _initialize(): run.call_deferred()
func run():
 var a=load("res://tests/fixtures/set1_mobs_mechanics.tscn").instantiate()
 root.add_child(a); current_scene=a
 await physics_frame
 for map in [0,1]:
  if map==1: a._switch_map(); await physics_frame
  for index in [0,6]:
   a._select_monster(index)
   var m=a.monster_owner
   a.player.mode="ghost"
   m.position=Vector2(16.5*128,512); m.set_physics_process(false)
   var goal=Vector2(18.5*128,384)
   for i in range(480):
    m.velocity.y += 1400.0/60.0
    if not m._follow_route(1.0/60.0,goal): m.velocity.x=0
    m.move_and_slide()
    await physics_frame
    if m.position.x > 18*128 and m.position.y < 410: break
   print("MAP ",map+1," monster ",index," final ",m.position)
   if m.position.x < 18*128 or m.position.y > 410: push_error("Upper route execution failed"); quit(1); return
 print("SHARED_UPPER_ROUTE_EXECUTION_OK")
 a.queue_free(); await process_frame; quit()
