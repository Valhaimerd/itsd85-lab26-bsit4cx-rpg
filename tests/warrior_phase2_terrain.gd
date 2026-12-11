extends SceneTree

func _initialize() -> void:
    run.call_deferred()

func run() -> void:
    var scene = load("res://tests/fixtures/class_qa/WarriorSkillQA.tscn").instantiate()
    root.add_child(scene)
    current_scene = scene
    await create_timer(0.3).timeout
    for test in [[1300.0, 560.0, 448.0], [1550.0, 448.0, 336.0], [1780.0, 336.0, 224.0]]:
        scene.body.global_position = Vector2(test[0], test[1])
        scene.body.velocity = Vector2.ZERO
        scene.transition = ""
        await create_timer(0.15).timeout
        if not scene.body.is_on_floor():
            push_error("Warrior did not settle on a test platform")
            quit(1)
            return
        Input.action_press("qa_jump")
        await create_timer(0.1).timeout
        Input.action_release("qa_jump")
        await create_timer(1.0).timeout
        if not scene.body.is_on_floor() or absf(scene.body.global_position.y - test[2]) > 3.0:
            push_error("Warrior could not jump from platform y=%s to y=%s; landed at %s" % [test[1], test[2], scene.body.global_position.y])
            quit(1)
            return
    Input.action_press("qa_crouch")
    await create_timer(0.06).timeout
    Input.action_release("qa_crouch")
    await create_timer(0.06).timeout
    Input.action_press("qa_crouch")
    await create_timer(0.06).timeout
    Input.action_release("qa_crouch")
    await create_timer(0.55).timeout
    if scene.body.global_position.y < 235.0:
        push_error("Warrior did not drop through the upper platform")
        quit(1)
        return
    print("WARRIOR_PHASE2_TERRAIN elevated platform jumps and drop-through passed")
    quit(0)
