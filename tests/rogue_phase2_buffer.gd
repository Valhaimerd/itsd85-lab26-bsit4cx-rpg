extends SceneTree

var failures := 0

func _initialize() -> void:
    run.call_deferred()

func check(value: bool, message: String) -> void:
    if not value:
        failures += 1
        push_error(message)

func run() -> void:
    var scene = load("res://tests/fixtures/class_qa/RogueSkillQA.tscn").instantiate()
    root.add_child(scene)
    current_scene = scene
    await create_timer(0.3).timeout
    var enemy = scene.get_node("TestEnemy")
    scene.body.global_position = enemy.global_position + Vector2(-150, 0)
    scene.body.velocity = Vector2.ZERO
    await create_timer(0.1).timeout
    scene._commit_skill(0, Vector2.RIGHT, Vector2.ZERO)
    await create_timer(0.09).timeout
    Input.action_press("qa_skill_1")
    await create_timer(0.04).timeout
    Input.action_release("qa_skill_1")
    await create_timer(0.05).timeout
    check(enemy.stun_left == 0.0 and scene.transition == "rogue_swipe", "Buffered powder must not interrupt Swipe")
    await create_timer(0.2).timeout
    check(enemy.stun_left == 0.0 and scene.transition == "rogue_powder", "Queued powder tap should start its pickup after Swipe")
    await create_timer(0.5).timeout
    check(enemy.stun_left > 0.0, "Queued powder tap should stun after its pickup delay")
    await create_timer(0.3).timeout

    scene.skill_cooldowns[0] = 0.0
    scene.skill_cooldowns[1] = 0.0
    scene.body.global_position = Vector2(430, 560)
    scene.body.velocity = Vector2.ZERO
    await create_timer(0.1).timeout
    scene._commit_skill(0, Vector2.RIGHT, Vector2.ZERO)
    await create_timer(0.09).timeout
    Input.action_press("qa_skill_1")
    await create_timer(0.04).timeout
    scene.cancel_skill_gesture(1)
    Input.action_release("qa_skill_1")
    await create_timer(0.03).timeout
    check(scene.transition == "rogue_swipe", "Canceling another queued gesture must preserve active Swipe")
    await create_timer(0.25).timeout
    check(scene.skill_cooldowns[1] == 0.0, "Canceled queued skill must not spend cooldown")
    print("ROGUE_PHASE2_BUFFER failures: ", failures)
    quit(1 if failures else 0)
