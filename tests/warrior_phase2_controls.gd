extends SceneTree

func _initialize() -> void:
    run.call_deferred()

func check(condition: bool, message: String) -> bool:
    if not condition:
        push_error(message)
        quit(1)
    return condition

func run() -> void:
    var scene = load("res://tests/fixtures/class_qa/WarriorSkillQA.tscn").instantiate()
    root.add_child(scene)
    current_scene = scene
    var hud = scene.get_node("SkillHUD")
    var enemy = scene.get_node("TestEnemy")
    var ally = scene.get_node("TestAlly")
    await create_timer(0.3).timeout
    scene.body.global_position = Vector2(560, 560)
    scene.body.velocity = Vector2.ZERO
    await create_timer(0.2).timeout

    # Simultaneous touch owners must remain independent.
    hud.begin_pointer(0, Vector2(220, 525))
    hud.move_pointer(0, Vector2(270, 525))
    hud.begin_pointer(1, Vector2(1140, 630))
    if not check(Input.is_action_pressed("qa_right") and Input.is_action_pressed("qa_attack"), "Two virtual controls did not stay held independently"): return
    hud.end_pointer(1, Vector2(1140, 630))
    if not check(Input.is_action_pressed("qa_right") and not Input.is_action_pressed("qa_attack"), "Releasing attack incorrectly released movement"): return
    hud.end_pointer(0, Vector2(270, 525))
    await create_timer(1.1).timeout

    # A dragged throw released onto cancel must not create a projectile.
    enemy.reset_fixture()
    scene.body.global_position = Vector2(560, 560)
    scene.body.velocity = Vector2.ZERO
    await create_timer(0.2).timeout
    var skill_point: Vector2 = hud.buttons.skill1.frame.position + Vector2(39, 39)
    hud.begin_pointer(2, skill_point)
    await create_timer(0.2).timeout
    if not check(scene.throw_aiming and hud.cancel_control.visible, "Holding Throw Weapon should expose cancellation"): return
    hud.move_pointer(2, Vector2(900, 200))
    hud.end_pointer(2, Vector2(900, 200))
    await create_timer(0.9).timeout
    if not check(enemy.hits == 0 and not scene.throw_aiming and scene.transition != "skill_throw", "Canceling aim must not fire"): return

    # Aiming canceled by losing focus must not release an unintended shot.
    hud.begin_pointer(3, skill_point)
    await create_timer(0.15).timeout
    hud.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
    await create_timer(0.6).timeout
    if not check(enemy.hits == 0 and not scene.throw_aiming, "Focus loss should cancel the held skill"): return

    # Moving interrupts a revive in progress.
    scene.body.global_position = ally.global_position
    scene.body.velocity = Vector2.ZERO
    await create_timer(0.2).timeout
    Input.action_press("qa_ally_revive")
    await create_timer(0.4).timeout
    Input.action_press("qa_right")
    await create_timer(0.1).timeout
    Input.action_release("qa_right")
    Input.action_release("qa_ally_revive")
    if not check(ally.downed and not scene.revive_holding and scene.revive_progress == 0.0, "Moving should interrupt revive"): return

    # Dash interrupts a held Whirlwind and can proceed immediately.
    scene.skill_cooldowns[0] = 0.0
    Input.action_press("qa_skill_weapon")
    await create_timer(0.2).timeout
    Input.action_press("qa_dash")
    await create_timer(0.1).timeout
    Input.action_release("qa_dash")
    Input.action_release("qa_skill_weapon")
    if not check(scene.transition == "dash" and not scene.effect_nodes.has("whirl"), "Dash should interrupt Whirlwind"): return
    await create_timer(0.4).timeout
    scene.skill_cooldowns[0] = 0.0
    Input.action_press("qa_skill_weapon")
    await create_timer(0.1).timeout
    Input.action_release("qa_skill_weapon")
    await create_timer(0.04).timeout
    if not check(scene.transition == "skill_whirl_recovery", "Whirlwind release should enter recovery"): return
    Input.action_press("qa_dash")
    await create_timer(0.03).timeout
    Input.action_release("qa_dash")
    if not check(scene.transition == "skill_whirl_recovery", "Dash on cooldown must not interrupt Whirlwind recovery"): return
    await create_timer(1.6).timeout
    scene.skill_cooldowns[0] = 0.0
    Input.action_press("qa_skill_weapon")
    await create_timer(0.1).timeout
    Input.action_release("qa_skill_weapon")
    await create_timer(0.04).timeout
    Input.action_press("qa_dash")
    await create_timer(0.06).timeout
    Input.action_release("qa_dash")
    if not check(scene.transition == "dash", "Dash should interrupt Whirlwind recovery"): return
    print("WARRIOR_PHASE2_CONTROLS simulated multi-touch, cancel, focus loss, revive interruption, channel and recovery dash passed")
    quit(0)
