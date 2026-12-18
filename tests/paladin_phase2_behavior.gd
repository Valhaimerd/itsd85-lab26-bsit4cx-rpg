extends SceneTree

var failures := 0

func _initialize() -> void:
    run.call_deferred()

func check(value: bool, message: String) -> void:
    if not value:
        failures += 1
        push_error(message)

func run() -> void:
    var scene = load("res://tests/fixtures/class_qa/PaladinSkillQA.tscn").instantiate()
    root.add_child(scene)
    current_scene = scene
    await create_timer(0.4).timeout
    check(scene.selected == 3, "Paladin must be selected")
    Input.action_press("qa_skill_weapon")
    await create_timer(0.08).timeout
    check(not scene.guard_active, "Guard must not protect during the raise")
    Input.action_release("qa_skill_weapon")
    await create_timer(0.24).timeout
    check(scene.guard_active, "A Guard tap must protect after the raise finishes")
    var old_health: float = scene.test_health
    scene.take_directional_damage(20.0, scene.facing)
    check(absf(scene.test_health - (old_health - 4.0)) < 0.01, "Front Guard reduces the hit by 70 percent before applying Armor")
    Input.action_press("qa_skill_weapon")
    await create_timer(0.08).timeout
    Input.action_release("qa_skill_weapon")
    await create_timer(0.3).timeout
    check(not scene.guard_active, "A second Guard tap lowers the shield")
    var enemy = scene.get_node("TestEnemy")
    var previous_hits: int = enemy.hits
    Input.action_press("qa_skill_1")
    await create_timer(0.2).timeout
    Input.action_release("qa_skill_1")
    await create_timer(0.3).timeout
    check(enemy.hits == previous_hits, "Early Purge release must cancel")
    Input.action_press("qa_skill_2")
    await create_timer(1.0).timeout
    Input.action_release("qa_skill_2")
    await create_timer(1.0).timeout
    check(scene.self_oath_remaining > 0.0, "Divine Oath without selected ally must empower self")
    await create_timer(0.5).timeout
    Input.action_press("qa_skill_3")
    await create_timer(0.1).timeout
    Input.action_release("qa_skill_3")
    await create_timer(0.1).timeout
    check(scene.banner_remaining > 0.0, "Battle Banner tap must activate")
    print("PALADIN_PHASE2_BEHAVIOR failures: ", failures)
    quit(1 if failures else 0)
