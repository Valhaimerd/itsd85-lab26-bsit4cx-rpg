extends SceneTree

const LIGHT_LAYERS := preload("res://scripts/world_light_layers.gd")

func _initialize() -> void:
    run.call_deferred()

func run() -> void:
    var arena = load("res://scenes/qa/characters/ClassTerrainQA.tscn").instantiate()
    arena.initial_class = 0
    root.add_child(arena)
    await process_frame
    arena.switch_class(5)
    var fire = arena.active
    check_fire_body_light(fire)
    var wall = fire._make_effect("wall_wall_formation")
    fire.add_child(wall)
    var spark = fire._make_effect("burn_particle")
    fire.add_child(spark)
    var meteor = load("res://scripts/fire_test_effect.gd").new()
    fire.add_child(meteor)
    meteor.launch(fire, "meteor", fire.body.global_position + Vector2(400, -400), fire.body.global_position + Vector2(1000, 0))
    await create_timer(0.2).timeout
    var lights = get_nodes_in_group("terrain_skill_lights")
    var wall_lights: Array[Node] = lights.filter(func(l): return l.source.get_ref() == wall)
    assert(wall_lights.size() == 1)
    check_fire_spell_light(wall_lights[0], fire.current)
    assert(lights.filter(func(l): return l.source.get_ref() == spark).is_empty())
    assert(get_nodes_in_group("meteor_flight_lights").filter(func(l): return l.source.get_ref() == meteor.visual).size() == 1)
    var flight_light = get_nodes_in_group("meteor_flight_lights").filter(func(l): return l.source.get_ref() == meteor.visual)[0]
    assert(is_equal_approx(flight_light.texture_scale * 64.0, 107.0 * 1.3))
    check_fire_spell_light(flight_light, fire.current)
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
    await check_backward_palette(warrior)
    Input.action_press("qa_skill_2")
    await physics_frame
    await physics_frame
    Input.action_release("qa_skill_2")
    for frame in range(120):
        if warrior.wild_left > 0.0 and warrior.effect_nodes.has("wind") and warrior.current.animation == &"idle":
            break
        await physics_frame
    assert(warrior.wild_left > 0.0 and warrior.effect_nodes.has("wind"), "Wild Charge must activate from normal input")
    await check_backward_palette(warrior)
    var wind_lights := lights_for_animation(&"wind_loop")
    assert(wind_lights.size() == 1, "Warrior skill lighting must survive an arena rename")
    # Keep Wild Charge active through the full Berserk pulse and expiry check.
    warrior.wild_left = warrior.WILD_DURATION
    await check_berserker_light(warrior, wind_lights[0])
    arena.switch_class(5)
    fire = arena.active
    check_fire_body_light(fire)
    await create_timer(0.3).timeout
    Input.action_press("qa_skill_weapon")
    await create_timer(0.52).timeout
    assert(fire.current.animation == &"cast_hold", "Fireball should enter the held cast through Skill QA input")
    var formation_lights := lights_for_animation(&"fireball_formation")
    assert(formation_lights.size() == 1)
    check_fire_spell_light(formation_lights[0], fire.current)
    Input.action_release("qa_skill_weapon")
    await physics_frame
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
    check_fire_spell_light(meteor_impacts[0], fire.current)
    var applied_burn: bool = fire._fire_skill_hit(fire.get_node("TestEnemy"), 1.0)
    assert(applied_burn)
    await create_timer(0.2).timeout
    var burning_lights := get_nodes_in_group("burning_status_lights")
    assert(burning_lights.size() == 1)
    var burning_light := burning_lights[0] as PointLight2D
    assert(burning_light.range_item_cull_mask == LIGHT_LAYERS.ALL, "Burning keeps its local status illumination")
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

func check_fire_body_light(fire: Node) -> void:
    var character_light := fire.body.get_node("CharacterLight") as PointLight2D
    assert(fire.current.light_mask == LIGHT_LAYERS.FIRE_MAGE_BODY)
    assert(character_light.range_item_cull_mask == LIGHT_LAYERS.ALL and character_light.color.is_equal_approx(Color.WHITE),
        "Fire Mage and the world still receive the ordinary white character light")

func check_fire_spell_light(light: PointLight2D, sprite: AnimatedSprite2D) -> void:
    assert(light.energy > 0.0 and (light.range_item_cull_mask & LIGHT_LAYERS.WORLD) != 0,
        "Fire spell effects should retain their world light")
    assert((light.range_item_cull_mask & sprite.light_mask) == 0,
        "Fire spell glow should not recolor the mage's body")

func check_backward_palette(warrior: Node2D) -> void:
    var sprite: AnimatedSprite2D = warrior.current
    assert(sprite.animation == &"idle" and sprite.get_instance_shader_parameter(&"material_offsets") == Vector3.ZERO)
    Input.action_press("qa_aim_right")
    Input.action_press("qa_left")
    Input.action_press("qa_attack")
    for frame in range(12):
        if sprite.animation == &"attack_move_backward":
            break
        await physics_frame
    assert(sprite.animation == &"attack_move_backward", "Opposing attack aim and movement must play the backward swing")
    assert(sprite.get_instance_shader_parameter(&"material_offsets") == Vector3(35, 32, 24),
        "The backward swing must use the idle-matched palette in both the ordinary and Wild Charge states")
    Input.action_release("qa_attack")
    Input.action_release("qa_left")
    Input.action_release("qa_aim_right")
    for frame in range(60):
        if sprite.animation == &"idle":
            break
        await physics_frame
    assert(sprite.animation == &"idle" and sprite.get_instance_shader_parameter(&"material_offsets") == Vector3.ZERO,
        "The Warrior must restore idle colors when the swing ends")

func check_berserker_light(warrior: Node2D, wind_light: PointLight2D) -> void:
    assert(wind_light.color.is_equal_approx(Color("ffb276")), "Wild Charge must keep its amber light")
    var character_light := warrior.body.get_node("CharacterLight") as PointLight2D
    var body_mask: int = warrior.current.light_mask
    assert(body_mask == LIGHT_LAYERS.WARRIOR_BODY)
    assert(character_light.color.is_equal_approx(Color.WHITE) and (character_light.range_item_cull_mask & body_mask) != 0)
    assert(wind_light.range_item_cull_mask == (LIGHT_LAYERS.ALL & ~body_mask),
        "Wild Charge must illuminate the world and other bodies while keeping the Warrior palette neutral")

    warrior._begin_skill(3)
    await physics_frame
    assert(lights_for_animation(&"berserk_aura").is_empty(), "Berserker must finish its cast before adding an aura light")
    for frame in range(180):
        if warrior.effect_nodes.has("aura"):
            break
        await physics_frame
    assert(warrior.berserk_left > 0.0 and warrior.effect_nodes.has("aura"))
    await process_frame
    var aura_lights := lights_for_animation(&"berserk_aura")
    assert(aura_lights.size() == 1)
    var aura_light: PointLight2D = aura_lights[0]
    var completion_lights := lights_for_animation(&"berserk_pulse")
    assert(completion_lights.size() == 1 and completion_lights[0].color.is_equal_approx(Color("ff5252")),
        "Berserker's completion light must be red")
    assert(aura_light.color.is_equal_approx(Color("ff5252")) and character_light.color.is_equal_approx(Color.WHITE),
        "Berserker must add a separate red light over the regular white light")
    assert(aura_light.range_item_cull_mask == LIGHT_LAYERS.ALL and completion_lights[0].range_item_cull_mask == LIGHT_LAYERS.ALL,
        "The Berserker aura and completion light must reach the Warrior and other actors")

    for frame in range(12):
        await physics_frame
    var low := aura_light.energy
    var high := aura_light.energy
    for frame in range(120):
        await physics_frame
        low = minf(low, aura_light.energy)
        high = maxf(high, aura_light.energy)
    var base_energy: float = aura_light.get("base_energy")
    assert(low < base_energy * 0.8 and high > base_energy * 1.2,
        "The aura must rise and fall noticeably after its initial fade-in")

    warrior.berserk_left = 0.01
    for frame in range(3):
        await physics_frame
    await process_frame
    var expiry_lights := lights_for_animation(&"berserk_end")
    assert(expiry_lights.size() == 1 and expiry_lights[0].color.is_equal_approx(Color("ff5252"))
        and expiry_lights[0].range_item_cull_mask == LIGHT_LAYERS.ALL,
        "Berserker's expiry light must be red")
    assert(not warrior.effect_nodes.has("aura") and aura_light.get("ending"))
    for frame in range(24):
        await physics_frame
    assert(not is_instance_valid(aura_light), "The aura light must fade out after Berserker ends")
    assert(is_instance_valid(wind_light) and wind_light.energy > 0.0)

func lights_for_animation(animation: StringName) -> Array[Node]:
    return get_nodes_in_group("terrain_skill_lights").filter(func(light):
        var sprite = light.source.get_ref()
        return is_instance_valid(sprite) and sprite is AnimatedSprite2D and sprite.animation == animation
    )
