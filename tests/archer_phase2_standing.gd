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
    Input.action_press("qa_crouch")
    await create_timer(0.8).timeout
    check(scene.crouched, "Archer must crouch for the standing test")
    Input.action_press("qa_attack")
    await create_timer(0.9).timeout
    check(not scene.crouched and scene.transition in ["bow_draw", "bow_hold"], "Holding bow while crouched must stand and start drawing")
    Input.action_release("qa_attack")
    await create_timer(0.95).timeout
    Input.action_press("qa_crouch")
    await create_timer(0.8).timeout
    Input.action_press("qa_skill_weapon")
    await create_timer(0.9).timeout
    check(not scene.crouched and scene.transition == "kick", "Holding kick while crouched must stand and start kicking")
    Input.action_release("qa_skill_weapon")
    Input.action_release("qa_crouch")
    print("ARCHER_PHASE2_STANDING failures: ", failures)
    quit(1 if failures else 0)
