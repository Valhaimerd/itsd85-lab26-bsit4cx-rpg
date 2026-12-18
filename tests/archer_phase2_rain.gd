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
    var scene = load("res://tests/fixtures/class_qa/ArcherSkillQA.tscn").instantiate()
    root.add_child(scene)
    current_scene = scene
    await delay(0.3)
    Input.action_press("qa_skill_3")
    await delay(0.25)
    Input.action_release("qa_skill_3")
    await delay(0.15)
    check(scene.rain_jobs.is_empty() and scene.skill_cooldowns[3] == 0.0, "Early Rain release must cancel without launches or cooldown")
    Input.action_press("qa_skill_3")
    Input.action_press("qa_aim_right")
    await delay(0.3)
    Input.action_release("qa_aim_right")
    await delay(0.65)
    check(scene.rain_valid, "Keyboard Rain aim must find a valid surface")
    check(scene.area_preview.visible and scene.area_preview.radius == 0.0 and not scene.area_preview.landing_segments.is_empty(),
        "Keyboard Rain aim must show a landing line")
    check(scene.target_cursor.visible and scene.target_cursor.global_position.is_equal_approx(scene.rain_target),
        "Rain must keep the cross on the selected center")
    Input.action_release("qa_skill_3")
    for _frame in range(12):
        await physics_frame
        if scene.shot_count >= 1:
            break
    check(not scene.area_preview.visible and not scene.target_cursor.visible, "The Rain landing guide must close on release")
    check(scene.shot_count == 1 and scene.rain_jobs.size() == 1, "Rain should launch its first pack on release")
    var steep_bundle_found := false
    for child in scene.get_children():
        if child.get_script() != null and child.get_script().resource_path == "res://scripts/archer_test_projectile.gd" and child.kind == "bundle":
            steep_bundle_found = child.launch_velocity.y < 0 and absf(child.launch_velocity.x / child.launch_velocity.y) < 0.3
    check(steep_bundle_found, "Rain bundle must follow the nearly vertical launch trajectory")
    scene.cancel_skill()
    await delay(2.0)
    check(scene.shot_count == 1 and scene.rain_spawned == 5, "Interruption must stop unlaunched packs but preserve five arrows from the first pack")
    scene.rain_spawned = 0
    scene.skill_cooldowns[3] = 0.0
    Input.action_press("qa_skill_3")
    await delay(1.0)
    Input.action_release("qa_skill_3")
    await delay(2.3)
    check(scene.shot_count == 3 and scene.rain_spawned == 15 and scene.rain_jobs.is_empty(), "A full cast must launch three bundles and fifteen arrows")
    print("ARCHER_PHASE2_RAIN failures: ", failures)
    quit(1 if failures else 0)
