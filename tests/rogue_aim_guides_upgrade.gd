extends SceneTree

var failures := 0

func _initialize() -> void:
    run.call_deferred()

func check(condition: bool, message: String) -> void:
    if not condition:
        failures += 1
        push_error(message)

func delay(seconds: float) -> void:
    await create_timer(seconds).timeout

func run() -> void:
    var scene = load("res://tests/fixtures/class_qa/RogueSkillQA.tscn").instantiate()
    root.add_child(scene)
    current_scene = scene
    await delay(0.3)
    if not "powder_guide" in scene:
        check(false, "Shock Powder needs a fixed-strength trajectory guide")
        quit(1)
        return
    scene.set_skill_aim(1, Vector2(100, -60), Vector2.ZERO)
    Input.action_press("qa_skill_1")
    await delay(0.15)
    var length_before: float = scene.powder_guide.path_length
    check(scene.powder_guide.visible and scene.powder_guide.points.size() > 1, "Directed powder throw must show its predicted path")
    await delay(0.35)
    check(absf(scene.powder_guide.path_length - length_before) < 0.1, "Holding powder must not increase its fixed throw strength")
    scene.cancel_skill()
    Input.action_release("qa_skill_1")
    await delay(0.1)
    check(not scene.powder_guide.visible, "Canceled powder aim must hide its guide")

    scene.set_skill_aim(1, Vector2(100, -40), Vector2.ZERO)
    Input.action_press("qa_skill_1")
    await delay(0.12)
    var expected_impact: Vector2 = scene.powder_guide.impact_position
    check(scene.powder_guide.impact_found, "Powder guide must indicate a contact when one is predicted")
    Input.action_release("qa_skill_1")
    await delay(0.55)
    var actual_impacts: Array[Vector2] = []
    for child in scene.get_children():
        if child.get_script() != null and child.get_script().resource_path == "res://scripts/rogue_test_projectile.gd" and child.kind == "sack":
            child.impacted.connect(func(at: Vector2): actual_impacts.append(at))
    await delay(1.1)
    check(actual_impacts.size() == 1 and actual_impacts[0].distance_to(expected_impact) <= 3.0, "Released powder must land at the displayed contact in an unchanged scene")

    var launch_speeds: Array[float] = []
    var seen_projectiles: Dictionary = {}
    for direction in [Vector2(30, -15), Vector2(150, -75)]:
        scene.skill_cooldowns[1] = 0.0
        check(scene._commit_skill(1, direction, Vector2.ZERO), "Directed powder throw should commit")
        await delay(0.55)
        for child in scene.get_children():
            if child.get_script() != null and child.get_script().resource_path == "res://scripts/rogue_test_projectile.gd" and child.kind == "sack" and not seen_projectiles.has(child.get_instance_id()):
                launch_speeds.append(child.launch_velocity.length())
                seen_projectiles[child.get_instance_id()] = true
        await delay(0.4)
    check(launch_speeds.size() == 2 and absf(launch_speeds[0] - launch_speeds[1]) < 0.01, "Short and long drags must use the same powder launch speed")

    scene.skill_cooldowns[2] = 0.0
    var hud = scene.get_node("SkillHUD")
    var skill_point: Vector2 = hud.buttons.skill2.frame.position + Vector2(39, 39)
    var base_camera: Vector2 = scene.get_node("Camera2D").global_position
    hud.begin_pointer(7, skill_point)
    await delay(0.1)
    check(scene._input_point(2).distance_to(scene.body.global_position + Vector2(0, -40)) < 1.0, "Target pointer must begin on the character")
    if not "target_cursor" in scene:
        check(false, "Target cursor must be drawn visibly over the character")
    else:
        check(scene.target_cursor.visible and scene.target_cursor.z_index > 0 and scene.target_cursor.global_position.distance_to(scene._input_point(2)) < 1.0, "Target cursor must appear over the character at the selector position")
    hud.move_pointer(7, skill_point + Vector2(130, 0))
    await delay(0.7)
    check(scene.get_node("Camera2D").global_position.x > base_camera.x + 30.0, "Camera should smoothly pan toward distant targeting")
    hud.end_pointer(7, Vector2(900, 200))
    await delay(0.8)
    check(scene.get_node("Camera2D").global_position.distance_to(base_camera) < 4.0, "Cancel must smoothly return the camera to the character")
    scene.set_skill_aim(3, Vector2(0, -130), scene.body.global_position + Vector2(0, -40 - scene.TARGET_RANGE))
    Input.action_press("qa_skill_3")
    await delay(0.7)
    var panned_y: float = scene.get_node("Camera2D").global_position.y
    Input.action_release("qa_skill_3")
    await delay(0.05)
    var returning_y: float = scene.get_node("Camera2D").global_position.y
    check(panned_y < returning_y and returning_y < base_camera.y, "Release must return the camera smoothly instead of snapping")
    await delay(0.8)
    check(scene.get_node("Camera2D").global_position.distance_to(base_camera) < 4.0, "Release must return the camera to the character")
    check(scene.aim_pointer.length < 160.0, "Swipe's arrow must be shorter than the previous guide")
    print("ROGUE_AIM_GUIDES_UPGRADE failures: ", failures)
    quit(1 if failures else 0)
