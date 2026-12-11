extends SceneTree

var scene: Node
var failures := 0

func _initialize() -> void:
    run.call_deferred()

func check(value: bool, message: String) -> void:
    if not value:
        failures += 1
        push_error(message)

func delay(seconds: float) -> void:
    await create_timer(seconds).timeout

func begin_throw() -> void:
    scene.skill_cooldowns[1] = 0.0
    Input.action_press("qa_skill_1")
    await delay(0.08)
    Input.action_release("qa_skill_1")
    await delay(0.04)
    check(scene.transition == "skill_throw", "Test requires a committed throw")

func tap(action: String) -> void:
    Input.action_press(action)
    await delay(0.04)
    Input.action_release(action)

func run() -> void:
    scene = load("res://tests/fixtures/class_qa/WarriorSkillQA.tscn").instantiate()
    root.add_child(scene)
    current_scene = scene
    await delay(0.3)

    await begin_throw()
    await delay(0.58)
    await tap("qa_skill_2")
    check(scene.transition == "skill_throw" and scene.wild_left == 0.0, "A queued skill must not interrupt the committed throw")
    await delay(0.28)
    check(scene.transition == "skill_wild", "A valid late tap must start Wild Charge after the throw")
    await delay(0.9)
    check(scene.wild_left > 0.0, "Buffered Wild Charge must complete normally")

    scene.wild_left = 0.0
    scene.skill_cooldowns[2] = 0.0
    await begin_throw()
    await delay(0.12)
    await tap("qa_skill_2")
    await delay(1.0)
    check(scene.transition != "skill_wild" and scene.wild_left == 0.0, "A completed tap before the final window must not be queued")

    if failures:
        print("WARRIOR_SKILL_BUFFER failures: ", failures)
        quit(1)
    else:
        print("WARRIOR_SKILL_BUFFER late tap, no early activation and early tap expiry passed")
        quit(0)
