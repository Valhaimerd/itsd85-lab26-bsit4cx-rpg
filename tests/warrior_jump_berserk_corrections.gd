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
    scene.berserk_left = 3.0
    check(is_equal_approx(scene._get_move_speed(), 240.0), "Berserker must remove the basic attack movement penalty")
    scene.berserk_left = 0.0
    check(is_equal_approx(scene._get_move_speed(), scene.MOVE_SPEED * 0.5), "Basic attacks without buffs still use half speed")
    scene.transition = ""
    scene.current.play("idle")
    scene.skill_cooldowns[3] = 0.0
    await pause(0.1)
    Input.action_press("qa_skill_3")
    await pause(0.05)
    Input.action_release("qa_skill_3")
    check(is_equal_approx(scene.preparation_total, 2.0), "Berserker's entire cast must be two seconds")
    await pause(1.75)
    check(scene.berserk_left == 0.0 and scene.transition in ["skill_berserk_start", "skill_berserk_loop"], "Berserker must not activate before two seconds")
    await pause(0.3)
    check(scene.berserk_left > 0.0 and scene.transition == "", "Berserker must activate after the two-second cast")
    print("WARRIOR_JUMP_BERSERK_CORRECTIONS failures: ", failures)
    quit(1 if failures else 0)
