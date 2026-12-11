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
    var upper = scene.get_node("TestEnemy")
    var lower = scene.get_node("TestEnemy2")
    scene.skill_aim[3] = Vector2(0, 50)
    scene.skill_world[3] = Vector2(795, 460)
    scene._update_rain_target(0.0)
    check(scene.rain_valid and scene.rain_surface == scene.get_node("Floor"), "Aiming below an upper platform must select lower ground")
    scene.skill_world[3] = Vector2(795, 350)
    scene._update_rain_target(0.0)
    check(scene.rain_valid and scene.rain_surface == scene.get_node("SoftPlatform"), "Aiming above the platform must still select that platform")
    upper.global_position = Vector2(795, 400)
    lower.global_position = Vector2(795, 555)
    var arrow = preload("res://scripts/archer_test_projectile.gd").new()
    scene.add_child(arrow)
    if not arrow.has_method("configure_rain"):
        check(false, "Rain arrows must carry their selected area and target surface")
        quit(1)
        return
    arrow.configure_rain(Vector2(795, 560), scene.RAIN_RADIUS, scene.get_node("Floor"))
    arrow.launch(scene, Vector2(795, 260), Vector2(0, 900), "rain")
    await create_timer(0.6).timeout
    check(upper.hits == 0, "An enemy above the selected circle must not be hit")
    check(lower.hits == 1, "Rain must pass the upper platform and hit an enemy inside the selected circle")
    check(not is_instance_valid(arrow), "Rain must stop at the selected lower ground")
    var embed_found := false
    for child in scene.get_children():
        if child is AnimatedSprite2D and child.animation == "rain_embed":
            embed_found = absf(child.global_position.y - 548.0) < 1.0
    check(embed_found, "Rain embed visual must be raised above the physical ground contact")
    print("ARCHER_RAIN_LOWER_PLATFORM failures: ", failures)
    quit(1 if failures else 0)
