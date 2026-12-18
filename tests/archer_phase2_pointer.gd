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
    var hud = scene.get_node("SkillHUD")
    check_bow_filter(scene, hud)
    await check_bow_release(scene, hud)
    var point: Vector2 = hud.buttons.skill3.frame.get_rect().get_center() + hud.right_controls.position
    hud.begin_pointer(11, point)
    await create_timer(0.1).timeout
    var radius: float = hud._wheel_radius(point)
    var origin: Vector2 = scene.body.global_position + Vector2(0, -40)
    check(absf(hud._world_point(point + Vector2.LEFT * radius, 3, 11).distance_to(origin) - scene.RAIN_RANGE) < 0.01, "Rain wheel edge must reach its actual range")
    hud.move_pointer(11, point + Vector2(-35, 0))
    await create_timer(0.9).timeout
    check(scene.rain_valid and scene.rain_target.x < scene.body.global_position.x and scene.facing == -1, "Mouse or touch drag must place a valid landing marker and face left")
    hud.end_pointer(11, point + Vector2(-35, 0))
    await create_timer(0.9).timeout
    check(scene.shot_count == 3 and scene.facing == -1, "Rain must launch all three packs toward the selected side")
    print("ARCHER_PHASE2_POINTER failures: ", failures)
    quit(1 if failures else 0)

func check_bow_filter(scene: Node, hud: Node) -> void:
    var center: Vector2 = hud.bases.attack.get_rect().get_center() + hud.right_controls.position
    scene.facing = 1
    hud.begin_pointer(21, center)
    hud.move_pointer(21, center + Vector2(0, 17))
    check(scene.attack_pointer_aim.is_equal_approx(Vector2.RIGHT), "A small drag should keep Archer's initial facing")
    hud.move_pointer(21, center + Vector2(0, 60))
    hud._advance_bow_aim(0.045)
    var single: Vector2 = scene.attack_pointer_aim
    check(single.angle() > 0.85 and single.angle() < 1.1, "One time constant should smooth toward a downward aim")
    hud.move_pointer(21, center + Vector2(0, 8))
    hud._advance_bow_aim(0.3)
    check(scene.attack_pointer_aim.dot(Vector2.DOWN) > 0.999, "Returning inside the dead zone should keep the last direction")
    Input.action_press("qa_aim_left")
    check(scene._attack_aim().is_equal_approx(Vector2.LEFT), "Keyboard aim must retain priority over the filtered pointer")
    Input.action_release("qa_aim_left")
    hud.cancel_pointer_inputs()
    check(scene.attack_pointer_aim == Vector2.ZERO and scene.bow_release_aim == Vector2.ZERO, "Cancel must clear both aim samples")
    hud.begin_pointer(22, center)
    hud.move_pointer(22, center + Vector2(0, 60))
    for _step in range(3):
        hud._advance_bow_aim(0.015)
    check(scene.attack_pointer_aim.is_equal_approx(single), "Equal elapsed time should produce equal aim at different frame rates")
    hud.cancel_pointer_inputs()
    scene.facing = -1
    hud.begin_pointer(23, center)
    hud.move_pointer(23, center + Vector2(-60, 3))
    hud._advance_bow_aim(0.2)
    hud.move_pointer(23, center + Vector2(-60, -3))
    hud._advance_bow_aim(0.045)
    check(scene.attack_pointer_aim.dot(Vector2.LEFT) > 0.99, "Aim must cross the angle wrap along the short path")
    hud.cancel_pointer_inputs()

func check_bow_release(scene: Node, hud: Node) -> void:
    var center: Vector2 = hud.bases.attack.get_rect().get_center() + hud.right_controls.position
    var shots: int = scene.projectile_count
    scene.facing = 1
    hud.begin_pointer(24, center)
    hud.move_pointer(24, center + Vector2(60, 23))
    await create_timer(0.73).timeout
    check(scene.transition == "bow_hold" and scene.powder_guide.visible, "A held drag should draw the bow and show its guide")
    var settled: Vector2 = scene.bow_aim
    check(settled.dot(Vector2(60, 23).normalized()) > 0.999, "A shallow down-right drag should settle to the actual angle")
    hud.end_pointer(24, center + Vector2(-40, 60))
    await physics_frame
    await physics_frame
    check(scene.projectile_count == shots + 1 and scene.bow_aim.is_equal_approx(settled), "Release should fire once along the settled guide despite a last touch position jump")
    await create_timer(0.5).timeout
    hud.begin_pointer(25, center)
    await create_timer(0.12).timeout
    hud.end_pointer(25, center)
    await create_timer(0.3).timeout
    check(scene.projectile_count == shots + 1 and scene.bow_release_aim == Vector2.ZERO, "Early release must clear its sample without firing")
    hud.begin_pointer(26, center)
    await create_timer(0.75).timeout
    check(scene.transition == "bow_hold", "Android touch cancellation must be tested during a drawn bow")
    var canceled := InputEventScreenTouch.new()
    canceled.index = 26
    canceled.position = hud.canvas.get_global_transform() * center
    canceled.canceled = true
    hud._input(canceled)
    await physics_frame
    await physics_frame
    check(scene.projectile_count == shots + 1 and not Input.is_action_pressed("qa_attack"), "An OS-canceled touch must abort the bow instead of firing")
