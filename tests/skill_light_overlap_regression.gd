extends SceneTree

func _initialize() -> void:
    run.call_deferred()

func run() -> void:
    var arena = load("res://scenes/qa/characters/ClassTerrainQA.tscn").instantiate()
    arena.initial_class = 0
    root.add_child(arena)
    await process_frame
    arena.switch_class(5)
    var fire = arena.active
    var wall = fire._make_effect("wall_wall_formation")
    fire.add_child(wall)
    var spark = fire._make_effect("burn_particle")
    fire.add_child(spark)
    var meteor = load("res://scripts/fire_test_effect.gd").new()
    fire.add_child(meteor)
    meteor.launch(fire, "meteor", fire.body.global_position + Vector2(400, -400), fire.body.global_position + Vector2(1000, 0))
    await create_timer(0.2).timeout
    var lights = get_nodes_in_group("terrain_skill_lights")
    assert(lights.filter(func(l): return l.source.get_ref() == wall).size() == 1)
    assert(lights.filter(func(l): return l.source.get_ref() == spark).is_empty())
    assert(get_nodes_in_group("meteor_flight_lights").filter(func(l): return l.source.get_ref() == meteor.visual).size() == 1)
    var flight_light = get_nodes_in_group("meteor_flight_lights").filter(func(l): return l.source.get_ref() == meteor.visual)[0]
    assert(is_equal_approx(flight_light.texture_scale * 64.0, 107.0 * 1.3))
    await physics_frame
    assert(flight_light.global_position.distance_to(meteor.visual.global_position) < 10.0)
    arena.switch_class(4)
    var priest = arena.active
    priest._start_barrier()
    await create_timer(0.2).timeout
    var barrier = get_nodes_in_group("priest_barrier_lights")[0]
    var cast = priest._make_effect("radiant_mini_formation")
    priest.add_child(cast)
    await create_timer(0.2).timeout
    assert(is_instance_valid(barrier) and barrier.energy > 0.0 and not barrier.ending)
    assert(barrier.source.get_ref().get_parent() == priest.barrier_body)
    assert(get_nodes_in_group("terrain_skill_lights").filter(func(l): return l.source.get_ref() == cast).size() == 1)
    arena.queue_free()
    await process_frame
    arena = load("res://scenes/qa/characters/ClassSkillQA.tscn").instantiate()
    arena.initial_class = 0
    arena.name = "RenamedSkillArena"
    root.add_child(arena)
    await process_frame
    var warrior = arena.active
    var wind = warrior._make_effect("wind_loop")
    warrior.add_child(wind)
    await process_frame
    assert(get_nodes_in_group("terrain_skill_lights").filter(func(l): return l.source.get_ref() == wind).size() == 1,
        "Warrior skill lighting must survive an arena rename")
    arena.switch_class(5)
    fire = arena.active
    spark = fire._make_effect("burn_particle")
    fire.add_child(spark)
    meteor = load("res://scripts/fire_test_effect.gd").new()
    fire.add_child(meteor)
    meteor.launch(fire, "meteor", fire.body.global_position + Vector2(400, -400), fire.body.global_position + Vector2(1000, 0))
    await create_timer(0.2).timeout
    assert(get_nodes_in_group("terrain_skill_lights").filter(func(l): return l.source.get_ref() == spark).is_empty())
    assert(get_nodes_in_group("meteor_flight_lights").filter(func(l): return l.source.get_ref() == meteor.visual).size() == 1)
    flight_light = get_nodes_in_group("meteor_flight_lights").filter(func(l): return l.source.get_ref() == meteor.visual)[0]
    assert(is_equal_approx(flight_light.texture_scale * 64.0, 107.0 * 1.3))
    fire._meteor_impact(fire.body.global_position + Vector2(180, 0))
    await create_timer(0.15).timeout
    var meteor_impacts = get_nodes_in_group("terrain_impact_lights").filter(func(l): return is_instance_valid(l.source.get_ref()) and l.source.get_ref().animation == "meteor_explosion")
    assert(meteor_impacts.size() == 1 and is_equal_approx(meteor_impacts[0].base_energy, 1.125))
    arena.switch_class(4)
    priest = arena.active
    priest._start_barrier()
    await create_timer(0.2).timeout
    var field_lights := get_nodes_in_group("priest_barrier_lights")
    assert(field_lights.size() == 1, "A renamed arena must attach exactly one Priest Barrier light")
    barrier = field_lights[0]
    cast = priest._make_effect("radiant_mini_formation")
    priest.add_child(cast)
    await create_timer(0.2).timeout
    assert(is_instance_valid(barrier) and barrier.energy > 0.0 and not barrier.ending)
    assert(barrier.source.get_ref().get_parent() == priest.barrier_body)
    assert(get_nodes_in_group("terrain_skill_lights").filter(func(l): return l.source.get_ref() == cast).size() == 1)
    print("SKILL_LIGHT_OVERLAP_REGRESSION_OK")
    arena.queue_free()
    await process_frame
    quit()
