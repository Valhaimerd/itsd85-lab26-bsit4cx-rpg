extends SceneTree
func _initialize(): run.call_deferred()
func run():
 var a=load("res://tests/fixtures/set1_mobs_mechanics.tscn").instantiate()
 root.add_child(a)
 current_scene=a
 await process_frame
 var generator=load("res://scripts/terrain_surface_sampler.gd").new()
 var surfaces=generator.sample(a.terrain,Vector2(46,42))
 if surfaces.is_empty(): push_error("no terrain surfaces discovered"); quit(1); return
 var has_bridge=false
 var has_slope=false
 for item in surfaces:
  if item.one_way: has_bridge=true
  if item.slope: has_slope=true
 if not has_bridge or not has_slope: push_error("missing platform or slope surfaces"); quit(1); return
 var count1=surfaces.size()
 a._switch_map()
 await physics_frame
 var second=generator.sample(a.terrain,Vector2(80,56))
 var platform_found=false
 var slope_found=false
 for item in second:
  if item.one_way: platform_found=true
  if item.slope: slope_found=true
 if second.is_empty() or not platform_found or not slope_found: push_error("map 2 surfaces missing"); quit(1); return
 print("TERRAIN_SAMPLER_OK map1=",count1," map2_boar=",second.size())
 a.queue_free()
 await process_frame
 quit()
