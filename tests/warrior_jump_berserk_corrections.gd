extends SceneTree

var failures := 0

func _initialize() -> void:
    run.call_deferred()

func check(condition: bool, message: String) -> void:
    if not condition:
        failures += 1
        push_error(message)

func pause(seconds: float) -> void:
    await create_timer(seconds).timeout

func run() -> void:
    var scene = load("res://tests/fixtures/class_qa/WarriorSkillQA.tscn").instantiate()
    root.add_child(scene)
    current_scene = scene
    await pause(0.3)
    var enemy = scene.get_node("TestEnemy")
    enemy.global_position = Vector2(500, 560)
    scene.body.global_position = Vector2(410, 560)
    scene.body.velocity = Vector2.ZERO
    await pause(0.1)
    Input.action_press("qa_attack")
    await pause(0.19)
    var phase_before: float = float(scene.current.frame) + scene.current.frame_progress
    Input.action_press("qa_jump")
    await pause(0.09)
    Input.action_release("qa_jump")
    var phase_after: float = float(scene.current.frame) + scene.current.frame_progress
    check(scene.transition == "attack" and scene.current.animation == &"attack_airborne", "Jumping during an attack must switch to airborne attack")
    check(scene.body.velocity.y < 0.0 and phase_after >= phase_before and phase_after < phase_before + 2.0, "The jump must rise without restarting the attack phase")
    await pause(0.32)
    check(enemy.hits == 1, "Jumping mid-swing must deliver the basic attack exactly once")
    Input.action_release("qa_attack")
    await pause(1.0)

    Input.action_press("qa_skill_weapon")
    await pause(0.15)
    check(scene.transition == "skill_whirlwind", "Whirlwind must begin while grounded")
    var spinning = scene.effect_nodes.get("whirl")
    Input.action_press("qa_jump")
    await pause(0.12)
    check(scene.transition == "skill_whirlwind" and scene.body.velocity.y < 0.0, "Warrior must jump while keeping Whirlwind active")
    check(is_instance_valid(spinning) and scene.effect_nodes.get("whirl") == spinning and scene.current.animation == &"whirlwind", "Jumping must preserve the same Whirlwind animation and effect")
    var was_airborne: bool = not scene.body.is_on_floor()
    var repeated_takeoffs := 0
    for tick in range(145):
        await physics_frame
        var airborne: bool = not scene.body.is_on_floor()
        if airborne and not was_airborne:
            repeated_takeoffs += 1
        was_airborne = airborne
    check(repeated_takeoffs >= 1 and scene.transition == "skill_whirlwind" and scene.effect_nodes.get("whirl") == spinning, "Holding jump must repeat without restarting Whirlwind")
    Input.action_release("qa_jump")
    Input.action_release("qa_skill_weapon")
    await pause(1.1)

    scene.transition = "attack"
    scene.wild_left = 3.0
    check(is_equal_approx(scene._get_move_speed(), 240.0), "Wild Charge must remove the basic attack movement penalty")
    scene.wild_left = 0.0
    scene.berserk_left = 10.0
    check(is_equal_approx(scene._get_move_speed(), scene.MOVE_SPEED * 2.0), "Berserker must double movement speed when the buff starts")
    scene.berserk_left = 3.0
    check(is_equal_approx(scene._get_move_speed(), scene.MOVE_SPEED * 0.5), "The Berserker speed boost must expire before the rest of the buff")
    scene.berserk_left = 0.0
    check(is_equal_approx(scene._get_move_speed(), scene.MOVE_SPEED * 0.5), "Basic attacks without buffs still use half speed")
    scene.transition = ""
    scene.current.play("idle")
    scene.skill_cooldowns[3] = 0.0
    await check_berserker(scene)
    print("WARRIOR_JUMP_BERSERK_CORRECTIONS failures: ", failures)
    quit(1 if failures else 0)

func check_berserker(scene: Node) -> void:
    var finishes: Array[bool] = []
    scene.skill_progress_finished.connect(func(_progress: float, completed: bool): finishes.append(completed))
    await pause(0.1)
    scene.facing = -1
    scene.current.flip_h = true
    Input.action_press("qa_skill_3")
    await pause(0.05)
    Input.action_release("qa_skill_3")
    check(is_equal_approx(scene.preparation_total, 2.0), "Berserker's entire cast must be two seconds")
    check(scene.current.animation == &"berserk_stomp" and scene.current.flip_h, "The stomp must start facing left")
    check(scene.current.get_instance_shader_parameter(&"material_offsets") == Vector3.ZERO, "Berserker must keep the idle palette")
    await pause(0.5)
    check(scene.current.animation == &"berserk_breathe" and scene.current.flip_h, "The planted breath must follow the stomp in the same direction")
    await pause(1.25)
    check(scene.current.animation == &"berserk_rise" and scene.current.flip_h, "The rise must play before completion and keep facing left")
    check(scene.berserk_left == 0.0 and not scene.effect_nodes.has("aura") and finishes.is_empty(), "Berserker must not activate during the rise")
    await pause(0.3)
    check(scene.berserk_left > 9.7 and scene.transition == "" and scene.current.animation == &"idle", "The full cast returns to idle and starts the buff")
    check(scene.effect_nodes.has("aura") and finishes == [true], "The full cast must signal completion once and start the red aura")

    scene._update_timers(scene.berserk_left)
    scene.skill_cooldowns[3] = 0.0
    scene.facing = 1
    scene.current.flip_h = false
    await pause(0.1)
    Input.action_press("qa_skill_3")
    await pause(0.05)
    Input.action_release("qa_skill_3")
    await pause(1.6)
    check(scene.current.animation == &"berserk_rise" and not scene.current.flip_h and scene.can_cancel_skill(), "The right-facing rise must remain cancelable")
    Input.action_press("qa_cancel_skill")
    await pause(0.05)
    Input.action_release("qa_cancel_skill")
    await pause(0.4)
    check(scene.transition == "" and scene.berserk_left == 0.0 and not scene.effect_nodes.has("aura"), "Canceling the rise must prevent activation")
    check(finishes == [true, false], "Canceling during the rise must signal only partial progress")

    scene.set_physics_process(false)
    scene._set_animation_rate(1.25)
    scene._begin_skill(3)
    scene._update_timers(0.4)
    # At 1.25× speed each 125 ms breath frame lasts 100 ms.
    for frame in range(8):
        check(scene.current.animation == &"berserk_breathe" and scene.current.frame == frame, "The scaled cast must play breath frame %d exactly once" % frame)
        scene._update_timers(0.1)
    check(scene.current.animation == &"berserk_rise" and scene.current.frame == 0, "Scaled time must start the rise at its first frame")
    scene._update_timers(0.39)
    check(scene.current.frame == 7 and is_zero_approx(scene.berserk_left), "The scaled rise reaches its last frame before activation")
    scene._update_timers(0.01)
    check(scene.transition == "" and is_equal_approx(scene.berserk_left, 10.0), "A 25 percent action speed buff finishes the cast in 1.6 seconds")
    check(finishes == [true, false, true], "The scaled cast must signal completion once")
