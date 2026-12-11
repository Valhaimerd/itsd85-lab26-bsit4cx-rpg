extends SceneTree

func _initialize() -> void:
    call_deferred("run")

func run() -> void:
    for index in range(8):
        if not await _check_drop(index, false):
            quit(1)
            return
    if not await _check_drop(0, true):
        quit(1)
        return
    print("STAGE1_PLAYER_DROP_OK")
    quit()

func _check_drop(index: int, whirlwind: bool) -> bool:
    var stage = load("res://scenes/stages/ancient_forest/Stage1QA.tscn").instantiate()
    root.add_child(stage)
    await process_frame
    assert(stage.activate_character(index))
    var actor = stage.player
    actor.body.global_position = Vector2(1920, 1280)
    for frame in range(8): await physics_frame
    assert(actor.body.is_on_floor())
    if whirlwind:
        Input.action_press("qa_skill_weapon")
        await physics_frame
        await physics_frame
        Input.action_release("qa_skill_weapon")
        assert(actor.current.animation == &"whirlwind")
        assert(actor.warrior_audio.loop_player.playing)
    var start_y: float = actor.body.global_position.y
    Input.action_press("qa_crouch")
    await physics_frame
    Input.action_release("qa_crouch")
    await physics_frame
    Input.action_press("qa_crouch")
    await physics_frame
    Input.action_release("qa_crouch")
    for frame in range(12): await physics_frame
    assert(actor.body.global_position.y > start_y + 1.0)
    if whirlwind:
        if not _assert_whirlwind_playing(actor):
            stage.free()
            return false
    for frame in range(80): await physics_frame
    assert(not actor.dropping)
    assert(actor.body.get_collision_exceptions().is_empty())
    if whirlwind:
        assert(actor.body.is_on_floor())
        if not _assert_whirlwind_playing(actor):
            stage.free()
            return false
    stage.free()
    return true

func _assert_whirlwind_playing(actor) -> bool:
    assert(actor.current.animation == &"whirlwind" and actor.current.is_playing(), "Whirlwind animation must continue through platform drop")
    assert(actor.effect_nodes["whirl"].is_playing(), "Whirlwind effect must continue through platform drop")
    assert(actor.warrior_audio.loop_player.playing, "Whirlwind sound must continue through platform drop")
    assert(actor.whirlwind_left > 0.0 and is_zero_approx(actor.skill_cooldowns[0]))
    return true
