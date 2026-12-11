extends SceneTree

var failures := 0

func _initialize() -> void:
    run.call_deferred()

func check(value: bool, message: String) -> void:
    if not value:
        failures += 1
        push_error(message)

func run() -> void:
    var scene = load("res://tests/fixtures/class_qa/ArcherSkillQA.tscn").instantiate()
    root.add_child(scene)
    current_scene = scene
    await create_timer(0.3).timeout
    Input.action_press("qa_skill_2")
    await create_timer(0.95).timeout
    Input.action_release("qa_skill_2")
    await create_timer(0.72).timeout
    Input.action_press("qa_skill_1")
    await create_timer(0.04).timeout
    Input.action_release("qa_skill_1")
    await create_timer(0.04).timeout
    check(scene.prepared_arrows == 0 and scene.queued_slot == 1, "A late Power Shot tap must queue without interrupting Barrage")
    await create_timer(0.25).timeout
    check(scene.prepared_arrows == 3, "The queued Power Shot must activate after the final recovery")
    print("ARCHER_PHASE2_BUFFER failures: ", failures)
    quit(1 if failures else 0)
