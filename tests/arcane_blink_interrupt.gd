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
    Input.action_press("qa_attack")
    Input.action_press("qa_right")
    await create_timer(0.2).timeout
    check(qa.transition == "attack", "Attack must be in progress for the Blink test")
    var previous_position: Vector2 = qa.body.global_position
    Input.action_press("qa_skill_3")
    await create_timer(0.3).timeout
    check(qa.blink_aiming and qa.transition == "attack" and qa.body.global_position.x > previous_position.x, "Blink aiming must preserve moving attack animation and movement")
    check(qa.target_cursor.global_position.is_equal_approx(qa.area_preview.global_position), "Blink cursor must be centered in the destination circle")
    Input.action_release("qa_skill_3")
    Input.action_release("qa_attack")
    Input.action_release("qa_right")
    await create_timer(0.15).timeout
    var found_departure := false
    var found_arrival := false
    for child in qa.get_children():
        if child is AnimatedSprite2D and child.animation == &"blink_departure":
            found_departure = is_equal_approx(child.scale.x * 33.0, qa.BLINK_RADIUS * 2.0)
        if child is AnimatedSprite2D and child.animation == &"blink_arrival":
            found_arrival = is_equal_approx(child.scale.x * 26.0, qa.BLINK_RADIUS * 2.0)
    check(found_departure and found_arrival, "Both Blink effects must match their actual damage-area width")
    qa.skill_cooldowns[3] = 0.0
    qa.body.global_position = Vector2(410, 400)
    qa.body.velocity = Vector2.ZERO
    qa.transition = "jump"
    qa.current.play("jump")
    await physics_frame
    var jump_start: Vector2 = qa.body.global_position
    Input.action_press("qa_skill_3")
    await create_timer(0.08).timeout
    check(qa.blink_aiming, "Blink may be aimed while airborne")
    Input.action_release("qa_skill_3")
    await create_timer(0.08).timeout
    check(qa.body.global_position.x > jump_start.x + 8.0, "Blink may execute while airborne")
    qa.skill_cooldowns[3] = 0.0
    qa.skill_cooldowns[1] = 0.0
    qa.body.global_position = Vector2(410, 560)
    qa.body.velocity = Vector2.ZERO
    qa.transition = ""
    await create_timer(0.2).timeout
    qa._begin_arcane(1)
    qa.arcane_target = qa.get_node("TestEnemy")
    qa._step_skill(1.0)
    qa._release_arcane(1)
    await create_timer(0.35).timeout
    var launched: int = qa.arcane_missiles_launched
    check(launched > 0 and launched < 12, "Missile volley must be running before interruption")
    Input.action_press("qa_skill_3")
    await create_timer(0.4).timeout
    check(qa.blink_aiming and qa.transition != "rogue_arcane_volley" and qa.arcane_missiles_launched == launched, "Blink immediately cancels the remaining missile volley")
    Input.action_release("qa_skill_3")
    await create_timer(0.1).timeout
    qa.queue_free()
    await process_frame
    print("ARCANE_BLINK_INTERRUPT failures: ", failures)
    quit(1 if failures else 0)
