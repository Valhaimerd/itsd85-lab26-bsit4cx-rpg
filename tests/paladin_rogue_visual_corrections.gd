extends SceneTree
var failures := 0
func _initialize() -> void:
    run.call_deferred()
func check(value: bool, msg: String) -> void:
    if not value:
        failures += 1
        push_error(msg)
func run() -> void:
    var scene = load("res://tests/fixtures/class_qa/PaladinSkillQA.tscn").instantiate()
    root.add_child(scene)
    current_scene = scene
    await create_timer(0.4).timeout
    check(absf(scene.GUARD_TIME - 0.4) < 0.001, "Guard raise and lower must use half the old duration")
    Input.action_press("qa_skill_weapon")
    await create_timer(0.1).timeout
    scene.set_skill_aim(0, Vector2(-50, 0), Vector2.ZERO)
    await create_timer(0.1).timeout
    check(not scene.guard_active and scene.facing == 1, "Guard must not redirect before the shield has been raised")
    await create_timer(0.35).timeout
    check(scene.guard_active, "Guard must finish the faster raise")
    scene.set_skill_aim(0, Vector2(-50, 0), Vector2.ZERO)
    await create_timer(0.1).timeout
    check(scene.guard_facing == -1 and scene.facing == -1, "Held Guard must turn when swiped after raising")
    Input.action_release("qa_skill_weapon")
    await create_timer(0.1).timeout
    Input.action_press("qa_skill_weapon")
    await create_timer(0.1).timeout
    Input.action_release("qa_skill_weapon")
    await create_timer(0.5).timeout
    check(scene.transition == "", "Guard must finish lowering in 0.4 seconds")
    scene._start_banner()
    await create_timer(0.9).timeout
    check(scene.banner_fx.animation == "banner_loop", "Banner must be waving")
    var particles := 0
    for child in scene.get_children():
        if child is AnimatedSprite2D and String(child.animation).begins_with("banner_particle_"):
            particles += 1
            check(scene._banner_area().has_point(child.global_position), "Banner particles must spawn within the support area")
    check(particles >= 3, "Banner must show several particle effects concurrently")
    scene.banner_fx.pause()
    var sheet: Image = (load("res://assets/characters/paladin/skills/RENDERED_PALADIN_MACESHIELD_BATTLEBANNER_WAVING.png") as Texture2D).get_image()
    for i in range(8):
        scene.banner_fx.frame = i
        scene._update_banner_placement()
        check(scene.banner_fx.position == Vector2(-scene.facing * 10, -94), "Banner placement must remain fixed across frames")
        var left := 64
        for x in range(64):
            if sheet.get_pixel(i * 64 + x, 59).a >= 0.5:
                left = mini(left, x)
        check(left == 31, "Native pole base must remain aligned in every frame")
    var self_point: Vector2 = scene.body.global_position + Vector2(0, -40)
    check(scene._paladin_target(self_point, 2) == scene.body, "Divine Oath must explicitly select self")
    scene._update_target_highlight(scene.body)
    check(scene.highlighted_target == scene.body and scene.current.material == scene.highlight_material, "Selected target must highlight")
    scene._update_target_highlight(null)
    check(scene.current.material == null, "Target highlight must restore original material")
    Input.action_press("qa_skill_2")
    await create_timer(0.9).timeout
    check(scene.area_preview.visible and scene.area_preview.radius == 120.0 and scene.highlighted_target == scene.body, "Divine Oath must highlight self and preview its real impact area")
    scene.target_selector_moved[2] = true
    scene.skill_aim[2] = Vector2(20, 0)
    scene.skill_world[2] = self_point
    Input.action_release("qa_skill_2")
    await create_timer(0.8).timeout
    check(scene.self_oath_remaining > 0.0, "Divine Oath must cast successfully when explicitly targeting self")
    var impact_found := false
    for child in scene.get_children():
        if child is AnimatedSprite2D and child.animation == "oath_impact":
            impact_found = absf(child.global_position.y + 25.0 * child.scale.y - scene.body.global_position.y) < 0.1 and absf(child.scale.x - 240.0 / 62.0) < 0.01 and is_equal_approx(child.scale.x, child.scale.y)
    check(impact_found, "Divine Oath's impact artwork must be raised to ground level")
    var enemy = scene.get_node("TestEnemy")
    enemy.global_position = scene.body.global_position + Vector2(scene.facing * 80, 0)
    scene.guard_facing = scene.facing
    scene._release_daggers(Vector2(scene.facing, 0))
    var motion_scaled := false
    var impact_scaled := false
    for child in scene.get_children():
        if child is AnimatedSprite2D and child.animation == "basic_motion":
            motion_scaled = is_equal_approx(child.scale.x, 2.6)
        if child is AnimatedSprite2D and child.animation == "basic_impact":
            impact_scaled = is_equal_approx(child.scale.x, 2.6)
    check(motion_scaled and impact_scaled, "Both mace effects must be scaled by 1.3")
    scene.banner_remaining = 0.0
    scene.queue_free()
    await process_frame
    print("PALADIN_ROGUE_VISUAL_CORRECTIONS failures: ", failures)
    quit(1 if failures else 0)
