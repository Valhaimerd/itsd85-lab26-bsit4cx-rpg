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
    var first = scene.get_node("TestEnemy")
    var second = scene.get_node("TestEnemy2")
    first.global_position = Vector2(900, 440)
    second.global_position = Vector2(900, 555)
    var arrow = preload("res://scripts/archer_test_projectile.gd").new()
    scene.add_child(arrow)
    arrow.configure_rain(Vector2(900, 560), scene.RAIN_RADIUS, scene.get_node("Floor"))
    arrow.launch(scene, Vector2(900, 250), Vector2(0, 600), "rain")
    await create_timer(0.7).timeout
    check(first.hits == 1 and second.hits == 1, "One falling arrow must penetrate both enemies exactly once")
    check(not is_instance_valid(arrow), "Falling arrow must terminate on ground contact")
    check(scene.rhythm_stacks == 0, "Falling skill arrows must not build Rhythm")
    print("ARCHER_PHASE2_PROJECTILES failures: ", failures)
    quit(1 if failures else 0)
