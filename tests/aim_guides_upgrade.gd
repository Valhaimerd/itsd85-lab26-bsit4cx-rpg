extends SceneTree

var failures := 0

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
    await create_timer(0.3).timeout
    if not "trajectory_guide" in scene:
        check(false, "Warrior needs a projectile trajectory guide")
        quit(1)
        return
    Input.action_press("qa_skill_1")
    await create_timer(0.2).timeout
    var guide = scene.trajectory_guide
    check(guide.visible and guide.points.size() > 1, "Aimed throw must show the predicted flight path")
    check(guide.line_width <= 3.0, "Throw guide must have a thin constant-width line")
    var early_length: float = guide.path_length
    await create_timer(0.6).timeout
    check(guide.path_length > early_length, "Warrior throw guide must extend as charge grows")
    var expected_impact: Vector2 = guide.impact_position
    check(guide.impact_found, "Warrior guide should show the predicted contact")
    Input.action_release("qa_skill_1")
    await create_timer(0.05).timeout
    check(not guide.visible, "Throw guide must hide on release")
    await create_timer(0.3).timeout
    var impacts: Array[Vector2] = []
    for child in scene.get_children():
        if child.get_script() != null and child.get_script().resource_path == "res://scripts/warrior_test_projectile.gd":
            child.impacted.connect(func(at: Vector2): impacts.append(at))
    await create_timer(0.65).timeout
    check(impacts.size() == 1 and impacts[0].distance_to(expected_impact) <= 3.0, "Released axe must land at the displayed contact in an unchanged scene")
    scene.skill_cooldowns[1] = 0.0
    scene.body.global_position = Vector2(410, 400)
    scene.body.velocity = Vector2(0, 100)
    await physics_frame
    await physics_frame
    if not scene.has_method("_predict_throw_origin"):
        check(false, "Airborne throw needs to predict the later release position")
    else:
        var predicted: Vector2 = scene._predict_throw_origin(Vector2.RIGHT)
        scene.throw_charge = 0.5
        scene._commit_throw(Vector2.RIGHT)
        while not scene.throw_spawned:
            await physics_frame
        var found := false
        for child in scene.get_children():
            if child.get_script() != null and child.get_script().resource_path == "res://scripts/warrior_test_projectile.gd":
                check(child.launch_origin.distance_to(predicted) <= 4.0, "Airborne prediction must match the actual later release origin")
                found = true
        check(found, "Airborne throw must spawn its projectile")
        await create_timer(0.9).timeout
        scene.body.global_position = Vector2(410, 530)
        scene.body.velocity = Vector2(0, 200)
        await physics_frame
        await physics_frame
        predicted = scene._predict_throw_origin(Vector2.RIGHT)
        scene.throw_charge = 0.5
        scene._commit_throw(Vector2.RIGHT)
        while not scene.throw_spawned:
            await physics_frame
        found = false
        for child in scene.get_children():
            if child.get_script() != null and child.get_script().resource_path == "res://scripts/warrior_test_projectile.gd":
                check(child.launch_origin.distance_to(predicted) <= 4.0, "Prediction must account for landing before release")
                found = true
        check(found, "Throw after landing must spawn its projectile")
    print("AIM_GUIDES_UPGRADE failures: ", failures)
    quit(1 if failures else 0)
