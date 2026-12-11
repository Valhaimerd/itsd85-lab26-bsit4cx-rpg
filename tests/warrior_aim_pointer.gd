extends SceneTree

var failures := 0

func _initialize() -> void:
    run.call_deferred()

func check(value: bool, message: String) -> void:
    if not value:
        failures += 1
        push_error(message)

func delay(seconds: float) -> void:
    await create_timer(seconds).timeout

func run() -> void:
    var scene = load("res://tests/fixtures/class_qa/WarriorSkillQA.tscn").instantiate()
    root.add_child(scene)
    current_scene = scene
    await delay(0.3)
    var pointer = scene.get("aim_pointer")
    if pointer == null:
        push_error("Missing the approved directional arrow pointer")
        quit(1)
        return
    check(not pointer.visible and pointer.z_index < 0, "Pointer must begin hidden and render behind the player")
    Input.action_press("qa_skill_1")
    await delay(0.15)
    check(pointer.visible, "Pointer must appear while Throw Weapon is aimed")
    check(pointer.global_position.is_equal_approx(scene._predict_throw_origin(scene._get_throw_direction())), "Guide must begin at the predicted projectile release position")
    check(is_equal_approx(pointer.modulate.a, 0.7), "Pointer should use the HUD's restrained opacity")
    for direction in [Vector2(50, 0), Vector2(0, -50), Vector2(-50, 0), Vector2(0, 50), Vector2(-30, -40)]:
        scene.set_pointer_aim(direction)
        await delay(0.05)
        var tangent: Vector2 = (pointer.points[1] - pointer.points[0]).normalized()
        check(tangent.dot(direction.normalized()) > 0.995, "Trajectory must begin in each cardinal or diagonal aim direction")
    scene.set_pointer_aim(Vector2.ZERO)
    Input.action_press("qa_aim_up")
    await delay(0.1)
    check((pointer.points[1] - pointer.points[0]).normalized().dot(Vector2.UP) > 0.995, "Trajectory must support keyboard aim")
    Input.action_release("qa_aim_up")
    scene.set_pointer_aim(Vector2(-30, -40))
    await delay(0.1)
    var shown_direction: Vector2 = (pointer.points[1] - pointer.points[0]).normalized()
    check(shown_direction.dot(Vector2(-30, -40).normalized()) > 0.995, "Trajectory must follow the drag direction")
    check(pointer.line_width <= 3.0, "Trajectory must remain thin")
    Input.action_release("qa_skill_1")
    await delay(0.1)
    check(not pointer.visible, "Pointer must hide when the skill is released")
    check(scene.throw_direction.dot(shown_direction) > 0.995, "Projectile direction must match the displayed trajectory")
    await delay(0.9)
    scene.skill_cooldowns[1] = 0.0
    Input.action_press("qa_left")
    Input.action_press("qa_skill_1")
    await delay(0.15)
    check(pointer.visible and (pointer.points[1] - pointer.points[0]).normalized().dot(Vector2.LEFT) > 0.995, "Without aim input, trajectory must follow movement direction")
    scene.cancel_skill()
    Input.action_release("qa_skill_1")
    Input.action_release("qa_left")
    await delay(0.1)
    check(not pointer.visible, "Pointer must hide when aiming is canceled")
    if failures:
        print("WARRIOR_AIM_POINTER failures: ", failures)
        quit(1)
    else:
        print("WARRIOR_AIM_POINTER trajectory direction, movement, release and cancellation passed")
        quit(0)
