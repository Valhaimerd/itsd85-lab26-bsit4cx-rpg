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
    if not "dagger_launches" in scene:
        check(false, "Rogue dagger attack delivery is missing")
        quit(1)
        return
    Input.action_press("qa_attack")
    await create_timer(0.1).timeout
    Input.action_release("qa_attack")
    await create_timer(0.35).timeout
    check(scene.dagger_launches == 0, "Releasing before dagger release must cancel the attack")
    Input.action_press("qa_attack")
    await create_timer(0.42).timeout
    check(scene.dagger_launches == 2, "One committed attack must launch exactly two daggers")
    Input.action_release("qa_attack")
    await create_timer(0.6).timeout
    check(scene.dagger_launches == 2, "Release after the throw must not spawn another pair")
    scene.dagger_launches = 0
    Input.action_press("qa_attack")
    await create_timer(0.1).timeout
    Input.action_press("qa_jump")
    await create_timer(0.12).timeout
    Input.action_release("qa_jump")
    check(scene.body.velocity.y < 0.0 and scene.current.animation == "attack_airborne", "Jumping mid-attack must preserve the attack and normal upward motion")
    await create_timer(0.3).timeout
    Input.action_release("qa_attack")
    check(scene.dagger_launches == 2, "Jumping during the attack must not duplicate the dagger pair")
    await create_timer(1.0).timeout
    scene.dagger_launches = 0
    Input.action_press("qa_attack")
    await create_timer(0.1).timeout
    scene.basic_elapsed = 0.299
    Input.action_press("qa_dash")
    await create_timer(0.07).timeout
    Input.action_release("qa_dash")
    Input.action_release("qa_attack")
    check(scene.dagger_launches == 0, "Dash before the release boundary must cancel the pair")
    print("ROGUE_PHASE2_ATTACK failures: ", failures)
    quit(1 if failures else 0)
