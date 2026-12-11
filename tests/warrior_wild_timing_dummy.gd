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
    check(scene.transition == "skill_wild" and scene.wild_left == 0.0, "Wild Charge must not finish halfway through activation")
    await create_timer(0.23).timeout
    var elapsed := float(wild_finish_usec - start_usec) / 1000000.0
    check(wild_finish_usec > 0 and elapsed >= 0.27 and elapsed <= 0.35, "Wild Charge animation must finish near 0.3 seconds")
    check(scene.wild_left > 0.0 and scene.transition != "skill_wild", "Wild Charge buff must begin after activation finishes")
    print("WILD_TIMING_DUMMY failures: ", failures, " activation seconds: ", elapsed)
    quit(1 if failures else 0)
