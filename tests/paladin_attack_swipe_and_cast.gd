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
    var scene = load("res://tests/fixtures/class_qa/PaladinSkillQA.tscn").instantiate()
    root.add_child(scene)
    current_scene = scene
    await delay(0.4)
    scene.body.global_position = Vector2(1200, 560)
    scene.body.velocity = Vector2.ZERO
    var left = scene.get_node("TestEnemy")
    var right = scene.get_node("TestEnemy2")
    left.global_position = Vector2(1120, 560)
    right.global_position = Vector2(1280, 560)
    scene.set_attack_aim(Vector2.RIGHT)
    Input.action_press("qa_attack")
    await delay(0.15)
    scene.set_attack_aim(Vector2.LEFT)
    await delay(0.22)
    check(right.hits == 1 and left.hits == 0, "The current mace swing must hit the original facing")
    await delay(0.83)
    check(left.hits >= 1 and scene.facing == -1, "A held joystick swipe must redirect the next swing and hit left")
    Input.action_release("qa_attack")
    await delay(0.8)
    scene.body.global_position = Vector2(410, 560)
    scene.body.velocity = Vector2.ZERO
    left.global_position = Vector2(720, 560)
    Input.action_press("qa_skill_1")
    await delay(0.9)
    scene.target_selector_moved[1] = true
    scene.skill_aim[1] = Vector2(60, 0)
    scene.skill_world[1] = left.global_position + Vector2(0, -40)
    Input.action_release("qa_skill_1")
    await delay(0.08)
    check(scene.transition == "rogue_mace_recover" and is_equal_approx(scene.current.get_playing_speed(), 1.5), "Purge release must use 1.5 times speed")
    await delay(0.5)
    check(scene.transition == "", "Purge release must finish in about 0.53 seconds")
    print("PALADIN_ATTACK_SWIPE_AND_CAST failures: ", failures)
    quit(1 if failures else 0)
