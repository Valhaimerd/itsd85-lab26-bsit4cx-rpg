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
    var scene = load("res://tests/fixtures/class_qa/RogueSkillQA.tscn").instantiate()
    root.add_child(scene)
    current_scene = scene
    await delay(0.3)
    var hud = scene.get_node("SkillHUD")
    var enemy = scene.get_node("TestEnemy")
    scene.body.global_position = Vector2(430, 560)
    scene.body.velocity = Vector2.ZERO
    scene.facing = -1
    var start: float = scene.body.global_position.x
    Input.action_press("qa_skill_weapon")
    await delay(0.04)
    Input.action_release("qa_skill_weapon")
    await delay(0.35)
    check(scene.body.global_position.x < start, "Swipe tap must follow facing direction")

    scene.skill_cooldowns[0] = 0.0
    scene.body.global_position = Vector2(430, 560)
    scene.body.velocity = Vector2.ZERO
    await delay(0.1)
    var point: Vector2 = hud.right_controls.position + hud.buttons.skill0.frame.get_rect().get_center()
    hud.begin_pointer(1, point)
    await delay(0.04)
    hud.move_pointer(1, point + Vector2(70, 0))
    hud.end_pointer(1, point + Vector2(70, 0))
    await delay(0.35)
    check(scene.body.global_position.x > 430.0, "Swipe drag must override facing direction")

    scene.body.global_position = enemy.global_position + Vector2(-60, 0)
    scene.body.velocity = Vector2.ZERO
    await delay(0.1)
    Input.action_press("qa_skill_1")
    await delay(0.04)
    Input.action_release("qa_skill_1")
    await delay(0.65)
    check(enemy.stun_left > 0.0, "Shock Powder tap must stun nearby dummy")
    await delay(0.25)
    scene.skill_cooldowns[2] = 0.0
    Input.action_press("qa_skill_2")
    await delay(0.04)
    Input.action_release("qa_skill_2")
    await delay(0.08)
    check(scene.skill_cooldowns[2] == 0.0, "Invalid target selection must not spend cooldown")

    scene.skill_cooldowns[0] = 0.0
    scene.body.global_position = Vector2(430, 560)
    scene.body.velocity = Vector2.ZERO
    scene.facing = 1
    await delay(0.1)
    Input.action_press("qa_skill_weapon")
    await delay(0.04)
    Input.action_release("qa_skill_weapon")
    await delay(0.1)
    var swipe_health: float = scene.test_health
    scene.take_test_damage(20.0)
    check(scene.test_health == swipe_health, "Swipe's early invulnerability must prevent eligible damage")
    await delay(0.25)
    scene.take_test_damage(20.0)
    check(scene.test_health == swipe_health - 19.0, "Armor mitigates the hit after Swipe ends")

    scene.qa_poison_chance = 1.0
    scene.poison_gate.clear()
    scene.dagger_hit(enemy, enemy.global_position)
    check(enemy.poison_left > 0.0, "Eligible dagger hit should trigger Coated Blades")
    enemy.health = 500.0
    enemy.regen_per_second = 50.0
    await delay(0.25)
    check(enemy.health <= 500.0, "Poison must suppress fixture regeneration")
    enemy.poison_left = 0.0
    await delay(0.25)
    check(enemy.health > 500.0, "Fixture regeneration must resume after poison")

    print("ROGUE_PHASE2_CONTROLS failures: ", failures)
    quit(1 if failures else 0)
