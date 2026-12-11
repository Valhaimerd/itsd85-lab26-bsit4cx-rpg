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
    scene.get_node("TestEnemy").global_position.x = 2200
    scene.get_node("TestEnemy2").global_position.x = 2400
    check(scene.arrow_speed_for_charge(0.0) > 500.0 and scene.arrow_speed_for_charge(1.0) > scene.arrow_speed_for_charge(0.0), "Arrow speed must increase with charge from a faster baseline")
    scene.set_attack_aim(Vector2(1, -0.35).normalized())
    Input.action_press("qa_attack")
    await create_timer(0.3).timeout
    check(scene.current.speed_scale >= 1.49, "Bow draw animation must play 1.5 times faster")
    check(scene.powder_guide.visible, "Draw must show the ballistic trajectory")
    var short_length: float = scene.powder_guide.path_length
    await create_timer(0.4).timeout
    check(scene.transition == "bow_hold", "Unbuffed draw should finish in about 0.53 seconds")
    await create_timer(0.84).timeout
    check(scene.charge_time >= scene.POWER_CHARGE_SECONDS - 0.02, "Bow should reach full charge within about 1.5 seconds from draw start")
    check(scene.powder_guide.visible and scene.powder_guide.path_length > short_length + 20.0, "Trajectory must lengthen as the arrow charges")
    var predicted: Vector2 = scene.powder_guide.impact_position
    var impacts: Array[Vector2] = []
    scene.child_entered_tree.connect(func(child: Node):
        if child.get_script() != null and child.get_script().resource_path == "res://scripts/archer_test_projectile.gd" and child.has_signal("impacted"):
            child.impacted.connect(func(at: Vector2): impacts.append(at))
    )
    Input.action_release("qa_attack")
    await create_timer(0.1).timeout
    var release_rate: float = scene.RELEASE_ANIMATION_SPEED * scene.BASIC_ATTACK_RATE
    check(scene.transition == "bow_release" and absf(scene.current.get_playing_speed() - release_rate) < 0.01, "Bow release must include its existing basic attack speed multiplier")
    await create_timer(0.32).timeout
    check(scene.transition != "bow_release", "The shortened release must finish in about 0.36 seconds")
    await create_timer(2.3).timeout
    check(impacts.size() == 1 and impacts[0].distance_to(predicted) <= 4.0, "Predicted arrow contact must match actual gravity-driven flight")
    var guide_origin := Vector2(700, 420)
    var initial_velocity := Vector2(650, 0)
    scene.powder_guide.update_trajectory(scene.get_world_2d().direct_space_state, guide_origin, initial_velocity, scene.ARCHER_PROJECTILE.ARROW_GRAVITY, scene.ARCHER_PROJECTILE.FLIGHT_LIFETIME, 1.0 / Engine.physics_ticks_per_second, scene.arrow_collision_exclusions())
    var platform_prediction: Vector2 = scene.powder_guide.impact_position
    check(platform_prediction.x > 830.0, "Arrow trajectory must ignore the one-way platform")
    var projectile = preload("res://scripts/archer_test_projectile.gd").new()
    scene.add_child(projectile)
    var platform_impacts: Array[Vector2] = []
    projectile.impacted.connect(func(at: Vector2): platform_impacts.append(at))
    projectile.launch(scene, guide_origin, initial_velocity, "basic")
    await create_timer(1.0).timeout
    check(platform_impacts.size() == 1 and platform_impacts[0].distance_to(platform_prediction) <= 4.0, "Arrow and guide must ignore the same one-way platforms")
    print("ARCHER_BOW_BALLISTICS failures: ", failures)
    quit(1 if failures else 0)
