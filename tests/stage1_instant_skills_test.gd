extends SceneTree

func _initialize() -> void:
    call_deferred("run")

func run() -> void:
    var archer_stage = load("res://scenes/stages/ancient_forest/Stage1QA.tscn").instantiate()
    root.add_child(archer_stage)
    await process_frame
    assert(archer_stage.activate_character(2))
    archer_stage.player._activate_power_shot()
    assert(archer_stage.player.prepared_arrows == 5)
    assert(is_equal_approx(archer_stage.player.skill_cooldowns[1], 10.0))
    assert(archer_stage.player.power_remaining > 0.0)
    archer_stage.free()
    var stage = load("res://scenes/stages/ancient_forest/Stage1QA.tscn").instantiate()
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
    var arcane_stage = load("res://scenes/stages/ancient_forest/Stage1QA.tscn").instantiate()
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
