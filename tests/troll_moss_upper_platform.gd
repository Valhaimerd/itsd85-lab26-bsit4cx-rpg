extends SceneTree
func _initialize(): run.call_deferred()
func run():
 var a=load("res://tests/fixtures/set1_mobs_mechanics.tscn").instantiate()
 root.add_child(a); current_scene=a
 await process_frame
 for index in [7,8]:
  a._select_monster(index)
  var m=a.monster_owner
  var p=a.player
  p.stop_preview(); p.mode="ghost"
  m.position=Vector2(1010,512); p.body.position=Vector2(1120,384)
  for i in range(15): await physics_frame
  p.mode="alive"
  m.facing=1
  if m._inside_bite_trigger(p.collision.global_position,1.0): push_error("Elevated player triggered attack %d" % index); quit(1); return
  var early_attack=false
  var min_y=512.0
  for i in range(240):
   await physics_frame
   if m.position.y > 460 and m.state in ["warning","attack"]: early_attack=true
   min_y=minf(min_y,m.position.y)
  print("MONSTER ",index," early=",early_attack," min_y=",min_y," final=",m.position)
  if early_attack or min_y > 400: push_error("platform pursuit failed %d" % index); quit(1); return
 a.queue_free(); await process_frame; quit()
