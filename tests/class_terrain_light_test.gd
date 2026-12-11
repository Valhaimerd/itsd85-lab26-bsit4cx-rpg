extends SceneTree
func _initialize(): run.call_deferred()
func run():
 var qa=load("res://scenes/qa/characters/ClassTerrainQA.tscn").instantiate()
 qa.initial_class = 0
 root.add_child(qa)
 await process_frame
 for pair in [[0,"berserk_pulse"],[1,"powder_burst"],[2,"power_flight"],[3,"purge_glow"],[4,"penance_bolt_flight"],[5,"fireball_flight"],[6,"icicle_flight"],[7,"missiles_missile_flight"]]:
  qa.switch_class(pair[0])
  var fx=qa.active._make_effect(pair[1])
  qa.active.add_child(fx)
  await process_frame
  var group = "terrain_impact_lights" if pair[1] == "powder_burst" else "terrain_skill_lights"
  var lights = get_nodes_in_group(group)
  assert(lights.size() == 1 and lights[0] is PointLight2D)
  print("LIGHT_OK ",pair[1])
  fx.queue_free()
  await create_timer(1.0).timeout
  assert(get_nodes_in_group(group).is_empty())
 qa.queue_free()
 await process_frame
 quit()
