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
    Input.action_press("qa_skill_weapon")
    await delay(0.2)
    scene.set_skill_aim(0, Vector2(-40, 0), Vector2.ZERO)
    await delay(0.8)
    var before: float = scene.body.position.x
    Input.action_press("qa_right")
    await delay(0.3)
    Input.action_release("qa_right")
    await delay(0.05)
    check(scene.guard_active and scene.facing == -1 and scene.body.position.x > before and scene.current.animation == "guard_hold", "Guard must move backward without changing shield facing")
    var hp: float = scene.test_health
    scene.take_directional_damage(20.0, 1)
    check(absf(scene.test_health - (hp - 18.0)) < 0.1, "Rear hits bypass Guard and still receive Armor reduction")
    Input.action_release("qa_skill_weapon")
    await delay(1.0)
    scene.body.global_position = Vector2(660, 560)
    scene.body.velocity = Vector2.ZERO
    scene.facing = 1
    scene.vanguard_cooldown = 0.0
    var enemy = scene.get_node("TestEnemy")
    var hits: int = enemy.hits
    Input.action_press("qa_attack")
    await delay(0.4)
    Input.action_release("qa_attack")
    await delay(0.1)
    check(enemy.hits > hits and enemy.stun_left > 0.0, "Vanguard must stun after an eligible basic hit")
    await delay(0.8)
    Input.action_press("qa_attack")
    await delay(0.65)
    Input.action_press("qa_skill_3")
    await delay(0.04)
    Input.action_release("qa_skill_3")
    await delay(0.3)
    check(scene.banner_remaining > 0.0, "A late Banner tap must start after a held basic attack finishes")
    Input.action_release("qa_attack")
    scene.banner_remaining = 0.01
    await delay(0.8)
    scene.skill_cooldowns[3] = 0.0
    scene.skill_cooldowns[2] = 0.0
    Input.action_press("qa_skill_2")
    await delay(1.0)
    Input.action_release("qa_skill_2")
    await delay(0.40)
    Input.action_press("qa_skill_3")
    await delay(0.05)
    Input.action_release("qa_skill_3")
    await delay(0.4)
    check(scene.banner_remaining > 0.0, "A valid Banner tap in late Oath recovery must execute after recovery")
    print("PALADIN_PHASE2_CONTROLS failures: ", failures)
    quit(1 if failures else 0)
