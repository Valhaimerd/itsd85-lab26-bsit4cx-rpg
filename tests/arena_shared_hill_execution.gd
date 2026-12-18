extends SceneTree
func _initialize(): run.call_deferred()
func run():
 var a=load("res://tests/fixtures/set1_mobs_mechanics.tscn").instantiate()
 root.add_child(a); current_scene=a
 await process_frame
 for map in [0,1]:
  if map==1: a._switch_map(); await physics_frame
  for index in [0,6]:
   a._select_monster(index)
   var m=a.monster_owner
   a.player.mode="ghost"
   var hill=11 if map==0 else 4
   m.position=Vector2((hill-0.5)*128,512)
   m.set_physics_process(false)
   var goal=Vector2((hill+3.5)*128,512)
   for i in range(750):
    m.velocity.y += 1400.0/60.0
    if not m._follow_route(1.0/60.0,goal): m.velocity.x=0
    m.move_and_slide()
    await physics_frame
    if m.position.x > goal.x-70: break
   print("MAP ",map+1," monster ",index," final ",m.position," goal ",goal)
   if m.position.x < goal.x-100: push_error("Hill route failed"); quit(1); return
 print("SHARED_HILL_EXECUTION_OK")
 a.queue_free(); await process_frame; quit()
