extends SceneTree
func _initialize(): run.call_deferred()
func run():
 var qa=load("res://scenes/qa/characters/ClassTerrainQA.tscn").instantiate()
 qa.initial_class = 0
 root.add_child(qa)
 await process_frame
 qa.switch_class(1)
 assert(is_equal_approx(load("res://scripts/terrain_skill_light.gd").impact_radius("powder_burst", "rogue", qa.active),qa.active.POWDER_STUN_RADIUS))
 qa.switch_class(3)
 assert(is_equal_approx(load("res://scripts/terrain_skill_light.gd").impact_radius("oath_impact", "paladin", qa.active),120.0))
 qa.switch_class(4)
 var mapping=load("res://scripts/terrain_skill_light.gd")
 assert(is_equal_approx(mapping.impact_radius("penance_impact", "priest", qa.active),qa.active.BOLT_RADIUS))
 assert(is_equal_approx(mapping.impact_radius("circle_healing_pulse", "priest", qa.active),qa.active.CIRCLE_RADIUS))
 var a=qa.active._make_effect("radiant_mini_formation")
 qa.active.add_child(a)
 await process_frame
 var ls=get_nodes_in_group("terrain_skill_lights")
 assert(ls.size()==1 and is_equal_approx(ls[0].base_energy,0.24*2.3))
 assert(is_equal_approx(ls[0].texture_scale,93.6/64.0))
 qa.switch_class(5)
 a=qa.active._make_effect("fireball_formation")
 qa.active.add_child(a)
 await process_frame
 ls=get_nodes_in_group("terrain_skill_lights")
 assert(ls.size()==1 and is_equal_approx(ls[0].base_energy,0.6))
 qa.active.transition="rogue_fire_fan"
 qa.active.fire_direction=Vector2.RIGHT
 qa.active._update_breath_lights()
 await process_frame
 assert(qa.active.get_meta("breath_light_anchors").size()==5)
 assert(get_nodes_in_group("terrain_area_lights").size()==5)
 for light in get_nodes_in_group("terrain_area_lights"):
  assert(is_equal_approx(light.base_energy,0.9))
  assert(is_equal_approx(light.texture_scale,93.6/64.0))
 assert(is_equal_approx(mapping.impact_radius("fireball_impact", "fire-mage", qa.active),48.0))
 assert(is_equal_approx(mapping.impact_radius("meteor_explosion", "fire-mage", qa.active),130.0))
 var fireball_point: Vector2 = qa.active.body.global_position + Vector2(140, -40)
 qa.active._fireball_impact(fireball_point, Vector2.LEFT)
 await process_frame
 var fireball_lights=get_nodes_in_group("terrain_impact_lights")
 assert(fireball_lights.size()==1 and is_equal_approx(fireball_lights[0].texture_scale,62.4/64.0))
 var fireball=fireball_lights[0].source.get_ref()
 assert(Vector2(fireball.get_meta("terrain_light_offset")).is_equal_approx(Vector2(-8,0)))
 fireball.queue_free()
 await create_timer(0.4).timeout
 qa.active._meteor_impact(qa.active.body.global_position + Vector2(180,0))
 await process_frame
 var impacts=get_nodes_in_group("terrain_impact_lights")
 assert(impacts.size()==1)
 assert(is_equal_approx(impacts[0].texture_scale,169.0/64.0))
 assert(is_equal_approx(impacts[0].base_energy,1.125))
 var explosion=impacts[0].source.get_ref()
 assert(is_equal_approx((explosion.global_position + Vector2(explosion.get_meta("terrain_light_offset"))).y,qa.active.body.global_position.y-8.0))
 qa.active.transition=""
 qa.active._update_breath_lights()
 await create_timer(1.0).timeout
 assert(get_nodes_in_group("terrain_area_lights").is_empty())
 qa.switch_class(6)
 a=qa.active._make_effect("nova_burst_and_fade")
 qa.active.add_child(a)
 await process_frame
 ls=get_nodes_in_group("terrain_impact_lights")
 assert(ls.size()==1 and is_equal_approx(ls[0].texture_scale,qa.active.NOVA_RADIUS * 1.3 / 64.0))
 var shard=qa.active._make_effect("blizzard_impact_1")
 qa.active.add_child(shard)
 await process_frame
 var shards=get_nodes_in_group("shard_impact_lights")
 assert(shards.size()==1 and is_equal_approx(shards[0].texture_scale,93.6/64.0))
 qa.switch_class(7)
 assert(is_equal_approx(mapping.impact_radius("blink_arrival", "arcane-mage", qa.active),qa.active.BLINK_RADIUS))
 assert(is_equal_approx(mapping.impact_radius("fissile_secondary_explosion", "arcane-mage", qa.active),qa.active.FISSILE_RADIUS))
 qa.active._update_beam_visual()
 await physics_frame
 await process_frame
 assert(qa.active.get_meta("beam_light_anchors").size()==4)
 assert(get_nodes_in_group("terrain_area_lights").size()==4)
 for light in get_nodes_in_group("terrain_area_lights"):
  assert(light.color.is_equal_approx(Color("c084ff")))
  assert(is_equal_approx(light.base_energy,0.45))
 qa.active.beam_line.queue_free()
 await create_timer(1.0).timeout
 assert(get_nodes_in_group("terrain_area_lights").is_empty())
 print("TERRAIN_LIGHT_REVISION_OK")
 qa.queue_free()
 await process_frame
 quit()
