extends SceneTree

func _initialize() -> void:
    run.call_deferred()

func run() -> void:
    var stage = load("res://scenes/stages/ancient_forest/Stage1QA.tscn").instantiate()
    root.add_child(stage)
    await process_frame
    assert(stage.activate_character(5))
    stage.set_physics_process(false)
    stage.player.set_physics_process(false)
    var actor = stage.player
    actor.transition = "rogue_fire_fan"
    actor.fire_direction = Vector2.RIGHT
    var origin: Vector2 = actor._staff_tip_global()
    var wall := StaticBody2D.new()
    var shape := RectangleShape2D.new()
    shape.size = Vector2(12, 260)
    var collision := CollisionShape2D.new()
    collision.shape = shape
    wall.add_child(collision)
    wall.position = origin + Vector2(40, 0)
    stage.add_child(wall)
    await physics_frame
    preload("res://scripts/channel_skill_lights.gd").update_breath(actor)
    for anchor in actor.get_meta("breath_light_anchors"):
        assert(anchor.global_position.x <= origin.x + 34.0, "Fire Breath light crossed the solid wall")
    await create_timer(0.3).timeout
    assert(actor.get_meta("breath_light_anchors").size() == 5)
    assert(get_nodes_in_group("terrain_area_lights").size() == 5)
    for light in get_nodes_in_group("terrain_area_lights"):
        assert(light.energy > 0.0)
    actor.transition = ""
    preload("res://scripts/channel_skill_lights.gd").update_breath(actor)
    await create_timer(0.5).timeout
    assert(get_nodes_in_group("terrain_area_lights").is_empty())
    stage.free()
    var second = load("res://scenes/stages/ancient_forest/Stage1QA.tscn").instantiate()
    root.add_child(second)
    await process_frame
    assert(second.activate_character(7))
    second.set_physics_process(false)
    second.player.set_physics_process(false)
    actor = second.player
    actor.beam_line = Line2D.new()
    actor.add_child(actor.beam_line)
    actor.beam_line.add_point(Vector2.ZERO)
    actor.beam_line.add_point(Vector2(100, 0))
    preload("res://scripts/channel_skill_lights.gd").update_beam(actor)
    await create_timer(0.3).timeout
    assert(actor.get_meta("beam_light_anchors").size() == 4)
    assert(get_nodes_in_group("terrain_area_lights").size() == 4)
    for light in get_nodes_in_group("terrain_area_lights"):
        assert(light.energy > 0.0)
    actor.beam_line.clear_points()
    preload("res://scripts/channel_skill_lights.gd").update_beam(actor)
    await create_timer(0.5).timeout
    assert(get_nodes_in_group("terrain_area_lights").is_empty(), "A beam without a segment must release all samples")
    second.free()

    var skills = load("res://scenes/qa/characters/ClassSkillQA.tscn").instantiate()
    skills.initial_class = 0
    root.add_child(skills)
    skills.switch_class(7)
    actor = skills.active
    actor.set_physics_process(false)
    actor.beam_line = Line2D.new()
    actor.add_child(actor.beam_line)
    actor.beam_line.add_point(Vector2.ZERO)
    actor.beam_line.add_point(Vector2(100, 0))
    await create_timer(0.15).timeout
    var lights := get_nodes_in_group("terrain_area_lights")
    assert(lights.size() == 4)
    for light in lights:
        assert(light.source.get_ref().get_parent() == actor.beam_line, "Class Skill QA samples must belong to the live beam line")
    skills.switch_class(0)
    await process_frame
    assert(get_nodes_in_group("terrain_area_lights").is_empty())
    skills.free()
    print("STAGE1_SPECIAL_LIGHTS_OK")
    quit()
