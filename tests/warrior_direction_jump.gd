extends SceneTree

var failures := 0

func _initialize() -> void:
    run.call_deferred()

func check(condition: bool, message: String) -> void:
    if not condition:
        failures += 1
        push_error(message)

func wait(seconds: float) -> void:
    await create_timer(seconds).timeout

func motion_effect(scene: Node) -> AnimatedSprite2D:
    var found: AnimatedSprite2D
    for child in scene.body.get_children():
        if child is AnimatedSprite2D and child.animation == &"basic_motion":
            found = child
    return found

func run() -> void:
    var scene = load("res://tests/fixtures/class_qa/WarriorSkillQA.tscn").instantiate()
    root.add_child(scene)
    current_scene = scene
    var hud = scene.get_node("SkillHUD")
    await wait(0.3)
    scene.body.global_position = Vector2(410, 560)
    Input.action_press("qa_right")
    var attack_center: Vector2 = hud.bases.attack.position + hud.bases.attack.size / 2.0
    hud.begin_pointer(11, attack_center + Vector2(-45, 0))
    await wait(0.2)
    check(scene.transition == "attack" and scene.facing == -1, "The first swing should face the attack stick, while moving backward")
    hud.move_pointer(11, attack_center + Vector2(45, 0))
    await wait(0.2)
    check(scene.facing == -1 and scene.current.flip_h, "A swing must keep its original facing while the stick changes")
    await wait(0.55)
    check(scene.transition == "attack" and scene.facing == 1 and not scene.current.flip_h, "The next swing should face right after switching the held attack stick")
    hud.move_pointer(11, attack_center + Vector2(-45, 0))
    await wait(0.15)
    check(scene.facing == 1, "The right-facing swing should not flip in mid-swing")
    await wait(0.75)
    check(scene.facing == -1 and scene.current.flip_h, "The next swing should face left after switching back")
    hud.end_pointer(11, attack_center + Vector2(-45, 0))
    Input.action_release("qa_right")
    await wait(0.9)
    check(scene.attack_pointer_aim == Vector2.ZERO, "Released attack stick must not leave a stale aim")

    Input.action_press("qa_aim_left")
    Input.action_press("qa_attack")
    await wait(0.2)
    check(scene.facing == -1, "Keyboard aim should start the swing facing left")
    Input.action_release("qa_aim_left")
    Input.action_press("qa_aim_right")
    await wait(0.2)
    check(scene.facing == -1, "Keyboard aim must not turn an in-progress swing")
    await wait(0.55)
    check(scene.facing == 1, "Keyboard aim should change the next held swing")
    Input.action_release("qa_attack")
    Input.action_release("qa_aim_right")
    await wait(0.9)

    scene.facing = 1
    scene._deliver_basic_hit()
    var right_effect := motion_effect(scene)
    check(right_effect != null and right_effect.position.x > 0.0 and not right_effect.flip_h, "Right-facing slash must sit ahead of the body")
    await wait(0.3)
    scene.facing = -1
    scene._deliver_basic_hit()
    var left_effect := motion_effect(scene)
    check(left_effect != null and left_effect.position.x < 0.0 and left_effect.flip_h, "Left-facing slash must mirror ahead of the body")
    await wait(0.3)

    scene.body.global_position = Vector2(410, 560)
    scene.body.velocity = Vector2.ZERO
    scene.transition = ""
    await wait(0.2)
    Input.action_press("qa_jump")
    var prior_velocity := 0.0
    var jump_count := 0
    for i in range(160):
        await physics_frame
        var next_velocity: float = scene.body.velocity.y
        if next_velocity < -400.0 and prior_velocity >= -400.0:
            jump_count += 1
        prior_velocity = next_velocity
    Input.action_release("qa_jump")
    check(jump_count >= 2, "Holding jump should trigger another jump after landing")
    await wait(1.1)
    hud.begin_pointer(12, Vector2(220, 525))
    hud.move_pointer(12, Vector2(220, 470))
    prior_velocity = 0.0
    jump_count = 0
    for i in range(160):
        await physics_frame
        var next_velocity: float = scene.body.velocity.y
        if next_velocity < -400.0 and prior_velocity >= -400.0:
            jump_count += 1
        prior_velocity = next_velocity
    hud.end_pointer(12, Vector2(220, 470))
    check(jump_count >= 2, "Holding the movement joystick up should repeat jumps")

    if failures:
        print("WARRIOR_DIRECTION_JUMP failures: ", failures)
        quit(1)
    else:
        print("WARRIOR_DIRECTION_JUMP buffered direction, forward slash placement, and held jump passed")
        quit(0)
