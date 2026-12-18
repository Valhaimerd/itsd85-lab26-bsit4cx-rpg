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
    var hud = qa.get_node("SkillHUD")
    var enemy = qa.get_node("TestEnemy")
    var enemy_position: Vector2 = enemy.global_position
    enemy.global_position = qa.body.global_position + Vector2(700.0, 0.0)
    var target_point: Vector2 = enemy.global_position + Vector2(0.0, -40.0)
    check(qa._select_target(1, target_point) == enemy, "Missiles reach beyond the Blast radius")
    check(qa._select_target(0, target_point) != enemy, "Blast keeps its original selection radius")
    enemy.global_position.x = qa.body.global_position.x + 716.0
    target_point.x = enemy.global_position.x
    check(qa._select_target(1, target_point) != enemy, "Missiles reject a target past 715 units")
    enemy.global_position = enemy_position
    var start: Vector2 = hud.buttons.skill0.frame.get_rect().get_center() + hud.right_controls.position
    var wheel: float = hud._wheel_radius(start)
    var dead := minf(12.0, wheel * 0.2)
    var target_offset: float = enemy.global_position.x - qa.body.global_position.x
    var fraction: float = target_offset / qa.target_range_for_skill(0)
    var point := start + Vector2.RIGHT * (dead + fraction * (wheel - dead))
    hud.begin_pointer(21, start)
    await create_timer(0.1).timeout
    hud.move_pointer(21, point)
    await create_timer(0.9).timeout
    check(qa.arcane_target == enemy and qa.range_preview.visible and qa.highlighted_target == enemy, "Blast pointer selects and highlights the enemy")
    var before: int = enemy.hits
    hud.end_pointer(21, point)
    await create_timer(0.1).timeout
    check(enemy.hits == before + 2, "Releasing prepared Blast hits its selected target")
    await create_timer(0.5).timeout
    var missile_start: Vector2 = hud.buttons.skill1.frame.get_rect().get_center() + hud.right_controls.position
    var missile_wheel: float = hud._wheel_radius(missile_start)
    var missile_dead := minf(12.0, missile_wheel * 0.2)
    var missile_offset: float = enemy.global_position.x - qa.body.global_position.x
    var missile_fraction: float = missile_offset / qa.target_range_for_skill(1)
    var missile_point := missile_start + Vector2.RIGHT * (missile_dead + missile_fraction * (missile_wheel - missile_dead))
    hud.begin_pointer(22, missile_start)
    await create_timer(0.1).timeout
    hud.move_pointer(22, missile_point)
    await create_timer(1.0).timeout
    check(qa.transition == "rogue_arcane_hold" and qa.arcane_target == enemy and qa.arcane_missiles_launched == 0, "Missiles select their target without firing while held")
    check(qa.range_preview.visible and is_equal_approx(qa.range_preview.radius, 715.0), "Missiles show their full selection radius")
    before = enemy.hits
    hud.end_pointer(22, missile_point)
    await create_timer(0.8).timeout
    check(enemy.hits > before and qa.arcane_missiles_launched > 0, "Released missiles fire and home toward the selected enemy")
    qa.cancel_skill()
    var launched_before: int = qa.arcane_missiles_launched
    await create_timer(0.4).timeout
    check(qa.arcane_missiles_launched == launched_before and launched_before < 12, "Cancel stops unlaunched missiles")
    Input.action_press("qa_skill_2")
    await create_timer(1.0).timeout
    check(qa.transition == "rogue_arcane_channel" and is_instance_valid(qa.beam_line), "Beam preparation starts its held channel")
    Input.action_release("qa_skill_2")
    await create_timer(0.1).timeout
    check(qa.transition == "rogue_arcane_recover" and not is_instance_valid(qa.beam_line), "Beam release stops the channel")
    qa.skill_time = 0.30
    var before_blink: Vector2 = qa.body.global_position
    Input.action_press("qa_skill_3")
    await physics_frame
    Input.action_release("qa_skill_3")
    await create_timer(0.3).timeout
    check(qa.body.global_position.x > before_blink.x + 8.0, "A Blink tap buffered during recovery executes afterward")
    qa.queue_free()
    await process_frame
    print("ARCANE_PHASE2_INPUT failures: ", failures)
    quit(1 if failures else 0)
