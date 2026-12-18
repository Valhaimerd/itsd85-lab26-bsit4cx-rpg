extends SceneTree

var failures := 0
var wild_finish_usec := 0

func _initialize() -> void:
    run.call_deferred()

func check(condition: bool, message: String) -> void:
    if not condition:
        failures += 1
        push_error(message)

func run() -> void:
    var scene = load("res://tests/fixtures/class_qa/WarriorSkillQA.tscn").instantiate()
    root.add_child(scene)
    current_scene = scene
    await create_timer(0.2).timeout
    var enemy = scene.get_node("TestEnemy")
    var initial_health: float = enemy.health
    for i in range(1000):
        enemy.receive_test_hit(100.0, true)
    check(enemy.alive and enemy.hits == 1000 and is_equal_approx(enemy.health, initial_health - 100000.0), "Dummy should survive sustained hits while tracking damage")
    check(enemy.slow_left > 0.0, "Dummy should continue recording hit effects")
    enemy.reset_fixture()
    check(enemy.health == initial_health and enemy.hits == 0, "Dummy reset should restore health and hit count")

    scene.current.animation_finished.connect(func():
        if scene.current.animation == "wild_activate":
            wild_finish_usec = Time.get_ticks_usec()
    )
    var start_usec := Time.get_ticks_usec()
    scene._begin_skill(2)
    check(is_equal_approx(scene.preparation_total, 0.3), "Wild Charge progress must use a 0.3-second duration")
    await create_timer(0.15).timeout
    check(scene.transition == "skill_wild" and scene.wild_left == 0.0, "Wild Charge stays in wind-up halfway through activation")
    var health: float = scene.test_health
    scene.receive_stage_damage(10.0)
    check(is_equal_approx(scene.test_health, health - 8.0), "Wind-up uses Warrior’s two base Armor")
    scene.test_health = health
    await create_timer(0.23).timeout
    var elapsed := float(wild_finish_usec - start_usec) / 1000000.0
    check(wild_finish_usec > 0 and elapsed >= 0.27 and elapsed <= 0.35, "Wild Charge animation must finish near 0.3 seconds")
    check(scene.wild_left > 5.8 and scene.wild_left <= 6.0 and scene.transition != "skill_wild",
        "Wild Charge grants its six-second buff after activation")
    check(is_equal_approx(scene._get_move_speed(), 240.0), "Wild Charge grants 240 movement speed")
    check(is_zero_approx(scene.skill_cooldowns[2]) and not scene._skill_eligible(2), "Active Wild Charge blocks recasting until expiry")
    scene.receive_stage_damage(8.0)
    check(is_equal_approx(scene.test_health, health), "Eight Armor fully mitigates an eight-point hit")
    scene.receive_stage_damage(12.0)
    check(is_equal_approx(scene.test_health, health - 4.0), "Wild Charge adds six flat Armor")
    scene.take_poison_damage(1.0)
    check(is_equal_approx(scene.test_health, health - 5.0), "Poison deals its full tick through Wild Charge Armor")

    scene._update_timers(scene.wild_left)
    check(is_zero_approx(scene.wild_left) and is_equal_approx(scene.skill_cooldowns[2], 10.0),
        "Wild Charge starts a ten-second cooldown at buff expiration")
    scene.receive_stage_damage(10.0)
    check(is_equal_approx(scene.test_health, health - 13.0), "Buff expiry restores Warrior’s two base Armor")
    scene._update_timers(9.99)
    check(not scene._skill_eligible(2), "Wild Charge stays on cooldown just before ten seconds")
    scene._update_timers(0.02)
    check(scene._skill_eligible(2), "Wild Charge becomes available after ten seconds")

    scene._begin_skill(2)
    scene.cancel_skill()
    check(is_zero_approx(scene.wild_left) and is_equal_approx(scene.skill_cooldowns[2], 10.0),
        "Canceling activation starts the ten-second cooldown with Armor at base")
    print("WILD_TIMING_DUMMY failures: ", failures, " activation seconds: ", elapsed)
    quit(1 if failures else 0)
