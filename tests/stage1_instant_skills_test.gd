extends SceneTree

func _initialize() -> void:
    call_deferred("run")

func run() -> void:
    var archer_stage = load("res://scenes/stages/Stage1/Stage1QA.tscn").instantiate()
    root.add_child(archer_stage)
    await process_frame
    assert(archer_stage.activate_character(2))
    for frame in range(8): await physics_frame
    var archer = archer_stage.player
    Input.action_press("qa_skill_1")
    await physics_frame
    await physics_frame
    Input.action_release("qa_skill_1")
    assert(archer.prepared_arrows == 5 and archer.power_remaining > 0.0)
    assert(is_zero_approx(archer.skill_cooldowns[1]))
    archer.prepared_arrows = 1
    Input.action_press("qa_attack")
    for frame in range(60):
        await physics_frame
        if archer.transition == "bow_hold":
            break
    assert(archer.transition == "bow_hold" and archer.draw_power)
    Input.action_release("qa_attack")
    await physics_frame
    await physics_frame
    assert(archer.prepared_arrows == 0 and is_zero_approx(archer.power_remaining))
    assert(archer.skill_cooldowns[1] > 9.9, "Firing the last prepared arrow starts Power Shot's full cooldown")
    archer_stage.free()
    var stage = load("res://scenes/stages/Stage1/Stage1QA.tscn").instantiate()
    root.add_child(stage)
    await process_frame
    assert(stage.activate_character(3))
    for frame in range(8): await physics_frame
    var paladin = stage.player
    paladin._begin_paladin(3)
    assert(paladin.banner_remaining > 0.0)
    assert(is_zero_approx(paladin.skill_cooldowns[3]))
    assert(is_equal_approx(paladin.action_speed_multiplier(), 1.25))
    assert(is_equal_approx(paladin.movement_speed_multiplier(), 1.2))
    stage.free()
    var arcane_stage = load("res://scenes/stages/Stage1/Stage1QA.tscn").instantiate()
    root.add_child(arcane_stage)
    await process_frame
    assert(arcane_stage.activate_character(7))
    for frame in range(8): await physics_frame
    var arcane = arcane_stage.player
    var before: Vector2 = arcane.body.global_position
    arcane._perform_blink(Vector2.RIGHT)
    assert(arcane.body.global_position.distance_to(before) > 8.0)
    assert(arcane.skill_cooldowns[3] > 0.0)
    arcane_stage.free()
    print("STAGE1_INSTANT_SKILLS_OK")
    quit()
