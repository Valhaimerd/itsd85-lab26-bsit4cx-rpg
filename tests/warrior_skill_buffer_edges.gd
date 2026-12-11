extends SceneTree

var scene: Node
var failures := 0
var starts := 0

func _initialize() -> void:
    run.call_deferred()

func check(value: bool, message: String) -> void:
    if not value:
        failures += 1
        push_error(message)

func delay(seconds: float) -> void:
    await create_timer(seconds).timeout

func setup() -> void:
    if is_instance_valid(scene):
        scene.queue_free()
        await process_frame
    for action in ["qa_skill_weapon", "qa_skill_1", "qa_skill_2", "qa_skill_3", "qa_dash", "qa_cancel_skill"]:
        if InputMap.has_action(action):
            Input.action_release(action)
    scene = load("res://tests/fixtures/class_qa/WarriorSkillQA.tscn").instantiate()
    root.add_child(scene)
    current_scene = scene
    starts = 0
    scene.skill_progress_started.connect(func(_icon, _action): starts += 1)
    await delay(0.15)

func late_wild() -> void:
    scene._begin_skill(2)
    while scene.transition == "skill_wild" and scene._skill_remaining() > 0.14:
        await physics_frame

func tap(action: String) -> void:
    Input.action_press(action)
    await delay(0.025)
    Input.action_release(action)
    await delay(0.025)

func run() -> void:
    await setup()
    await late_wild()
    await tap("qa_skill_3")
    await tap("qa_skill_1")
    await delay(0.15)
    check(scene.transition == "skill_throw", "Most recent valid tap should replace an earlier queued skill")

    await setup()
    scene.skill_cooldowns[3] = 10.0
    await late_wild()
    await tap("qa_skill_1")
    await tap("qa_skill_3")
    await delay(0.15)
    check(scene.transition == "skill_throw", "A skill on cooldown must not replace an earlier valid request")

    await setup()
    scene._begin_skill(2)
    Input.action_press("qa_skill_3")
    await delay(0.04)
    check(scene.pending_skill.is_empty() and starts == 1, "Holding before the window must not start or queue early")
    await delay(0.4)
    check(scene.transition == "skill_berserk_start" or scene.transition == "skill_berserk_loop", "An early held skill should queue upon entering the window")
    Input.action_release("qa_skill_3")

    await setup()
    await late_wild()
    var hud = scene.get_node("SkillHUD")
    var skill_point: Vector2 = hud.buttons.skill3.frame.position + Vector2(39, 39)
    hud.begin_pointer(42, skill_point)
    await delay(0.04)
    hud.end_pointer(42, Vector2(900, 200))
    await delay(0.2)
    check(scene.wild_left > 0.0 and scene.transition != "skill_berserk_start", "Dragging a pending touch gesture to Cancel must leave the active skill intact")

    await setup()
    scene._begin_skill(0)
    scene._end_whirlwind()
    await tap("qa_skill_3")
    await delay(0.2)
    check(scene.transition == "skill_berserk_start", "A late tap during Whirlwind recovery should start at its end")

    await setup()
    scene._begin_skill(3)
    while scene.transition != "skill_berserk_loop":
        await physics_frame
    while scene.transition == "skill_berserk_loop" and scene.channel_left > 0.14:
        await physics_frame
    await tap("qa_skill_2")
    await delay(0.2)
    check(scene.berserk_left > 0.0 and scene.transition == "skill_wild", "A queued skill must wait until Berserker's channel and buff complete")

    await setup()
    await late_wild()
    await tap("qa_skill_weapon")
    await delay(0.2)
    check(scene.transition != "skill_whirlwind", "Released Whirlwind must not start from the buffer")

    await setup()
    await late_wild()
    Input.action_press("qa_skill_weapon")
    await delay(0.2)
    check(scene.transition == "skill_whirlwind", "Held Whirlwind should start after the prior skill")
    Input.action_release("qa_skill_weapon")

    await setup()
    await late_wild()
    scene.set_pointer_aim(Vector2(-40, -30))
    await tap("qa_skill_1")
    scene.set_pointer_aim(Vector2.RIGHT * 40)
    await delay(0.2)
    check(scene.transition == "skill_throw" and scene.throw_power == 0.0, "A released queued throw should commit once with no free charge")
    check(scene.throw_direction.is_equal_approx(Vector2(-0.8, -0.6)), "Queued throw must preserve the direction at release")

    await setup()
    await late_wild()
    Input.action_press("qa_skill_1")
    await delay(0.06)
    check(starts == 1 and not scene.throw_aiming, "Pending throw should not start the charge bar")
    await delay(0.14)
    check(scene.throw_aiming and scene.throw_charge < 0.2, "Held throw should only start charging after the prior skill")
    Input.action_release("qa_skill_1")

    await setup()
    await late_wild()
    Input.action_press("qa_skill_3")
    await delay(0.04)
    scene.cancel_skill_gesture(3)
    await delay(0.2)
    check(scene.wild_left > 0.0 and scene.transition != "skill_berserk_start" and scene.transition != "skill_berserk_loop", "Canceling a queued gesture must preserve the active skill and suppress the held input")
    Input.action_release("qa_skill_3")

    await setup()
    scene._begin_skill(1)
    scene._commit_throw()
    await delay(0.4)
    var projectile: Node
    for child in scene.get_children():
        if child.get_script() != null and child.get_script().resource_path == "res://scripts/warrior_test_projectile.gd":
            projectile = child
    check(is_instance_valid(projectile), "Committed throw should produce a projectile")
    scene.cancel_skill()
    check(is_instance_valid(projectile), "Canceling a skill must not remove a released projectile")

    await setup()
    await late_wild()
    await tap("qa_skill_3")
    scene.skill_cooldowns[3] = 10.0
    await delay(0.2)
    check(scene.wild_left > 0.0 and scene.transition != "skill_berserk_start", "Eligibility must be rechecked when the queued skill would start")

    await setup()
    await late_wild()
    await tap("qa_skill_3")
    Input.action_press("qa_crouch")
    await delay(0.2)
    check(scene.transition != "skill_berserk_start", "A queued grounded skill must not start while crouch is held")
    Input.action_release("qa_crouch")

    await setup()
    await late_wild()
    Input.action_press("qa_skill_3")
    await delay(0.04)
    Input.action_press("qa_dash")
    await delay(0.2)
    check(scene.pending_skill.is_empty() and scene.transition != "skill_berserk_start", "Dash must clear the queued skill and suppress a still-held request")
    Input.action_release("qa_dash")
    Input.action_release("qa_skill_3")

    await setup()
    await late_wild()
    Input.action_press("qa_skill_3")
    await delay(0.04)
    scene.cancel_skill()
    await delay(0.2)
    check(scene.pending_skill.is_empty() and scene.transition != "skill_berserk_start" and scene.wild_left == 0.0, "Global cancel must clear both actions without reviving a held request")
    Input.action_release("qa_skill_3")

    print("WARRIOR_SKILL_BUFFER_EDGES failures: ", failures)
    quit(1 if failures else 0)
