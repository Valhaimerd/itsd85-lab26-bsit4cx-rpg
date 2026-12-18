extends SceneTree

var failures := 0

func check(ok: bool, message: String) -> void:
    if not ok:
        failures += 1
        push_error(message)

func _initialize() -> void:
    run.call_deferred()

func run() -> void:
    var qa = load("res://tests/fixtures/class_qa/ArcaneMageSkillQA.tscn").instantiate()
    root.add_child(qa)
    current_scene = qa
    await create_timer(0.3).timeout
    qa.body.global_position = Vector2(850, 560)
    qa.facing = 1
    qa.skill_aim[2] = Vector2(100, 0)
    var first = qa.get_node("TestEnemy")
    var second = qa.get_node("TestEnemy2")
    first.global_position = Vector2(930, 560)
    second.global_position = Vector2(980, 560)
    await physics_frame
    await physics_frame
    var before: int = first.hits
    qa._update_beam_visual()
    check(qa.beam_impacts.size() == 2, "Each enemy along the beam needs one impact")
    check(is_instance_valid(qa.beam_wall_impact), "Solid wall needs an impact")
    check(first.hits == before, "Visual updates must not cause damage")
    var impact = qa.beam_impacts.get(first.get_instance_id())
    qa._update_beam_visual()
    check(qa.beam_impacts.get(first.get_instance_id()) == impact, "Contact should reuse the existing impact")
    first.global_position.x += 10
    await physics_frame
    await physics_frame
    qa._update_beam_visual()
    check(qa.beam_impacts.get(first.get_instance_id()) == impact and absf(impact.global_position.x - first.global_position.x) < 1.0, "Impact must follow its moving target")
    first.global_position.y = 250
    await physics_frame
    await physics_frame
    qa._update_beam_visual()
    check(not qa.beam_impacts.has(first.get_instance_id()), "Impact must disappear when enemy leaves the beam")
    qa.skill_aim[2] = Vector2(0, -100)
    qa.body.global_position = Vector2(400, 560)
    await physics_frame
    qa._update_beam_visual()
    check(qa.beam_impacts.is_empty(), "Impacts must follow the current direction")
    check(not is_instance_valid(qa.beam_wall_impact), "Free-space endpoint must not get a wall impact")
    var beam_start := qa.beam_line.get_point_position(0) as Vector2
    var beam_end := qa.beam_line.get_point_position(1) as Vector2
    check(is_equal_approx(beam_start.distance_to(beam_end), 760.0), "The free-space beam reaches 760 units")
    qa.active_slot = 2
    qa.transition = "rogue_arcane_prepare"
    qa._update_camera_and_pointer(0.0)
    check(qa.powder_guide.visible and qa.powder_guide.impact_position.is_equal_approx(qa.to_global(beam_end)), "Beam guide ends at the same point as the beam")
    qa.transition = ""
    qa.active_slot = -1
    var platform := StaticBody2D.new()
    platform.collision_layer = 1
    var platform_shape := CollisionShape2D.new()
    var rectangle := RectangleShape2D.new()
    rectangle.size = Vector2(120, 10)
    platform_shape.shape = rectangle
    platform_shape.one_way_collision = true
    platform.add_child(platform_shape)
    qa.add_child(platform)
    platform.global_position = qa.body.global_position + qa._staff_tip_offset() + Vector2(0, -100)
    await physics_frame
    await physics_frame
    qa._update_beam_visual()
    check(not is_instance_valid(qa.beam_wall_impact), "Passed one-way platform must not get a wall impact")
    qa._clear_arcane_fx()
    check(qa.beam_impacts.is_empty() and not is_instance_valid(qa.beam_wall_impact), "Cancellation must clean up impacts")
    qa.queue_free()
    await process_frame
    print("ARCANE_BEAM_IMPACT failures: ", failures)
    quit(1 if failures else 0)
