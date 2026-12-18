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
    scene._begin_aim(3)
    scene.skill_aim[3] = Vector2(0, 50)
    scene.skill_world[3] = Vector2(795, 460)
    scene._update_rain_target(0.0)
    check(scene.rain_valid and scene.rain_target.is_equal_approx(Vector2(795, 560)), "Aiming below an upper platform must select lower ground")
    scene.skill_world[3] = Vector2(795, 350)
    scene._update_rain_target(0.0)
    check(scene.rain_valid and scene.rain_target.is_equal_approx(Vector2(795, 432)), "Aiming above the platform must select its top")
    scene._update_camera_and_pointer(0.0)
    var has_upper_segment := false
    var has_lower_segment := false
    for segment in scene.area_preview.landing_segments:
        var point: Vector2 = scene.area_preview.to_global(segment[0])
        has_upper_segment = has_upper_segment or absf(point.y - 432.0) < 2.0
        has_lower_segment = has_lower_segment or absf(point.y - 560.0) < 2.0
    check(scene.area_preview.visible and has_upper_segment and has_lower_segment,
        "Rain must show separate landing lines on the platform and the floor beyond its edge")
    upper.global_position = Vector2(795, 400)
    lower.global_position = Vector2(880, 555)
    for x in [795.0, 880.0]:
        var arrow = preload("res://scripts/archer_test_projectile.gd").new()
        scene.add_child(arrow)
        arrow.launch(scene, Vector2(x, 260), Vector2(0, 900), "rain", 432.0)
    await create_timer(0.6).timeout
    check(upper.hits == 1 and lower.hits == 1,
        "With the same selected height, arrows must hit the platform enemy and the enemy below its edge")
    var upper_embed := false
    var lower_embed := false
    for child in scene.get_children():
        if child is AnimatedSprite2D and child.animation == "rain_embed":
            upper_embed = upper_embed or absf(child.global_position.y - 420.0) < 1.0
            lower_embed = lower_embed or absf(child.global_position.y - 548.0) < 1.0
    check(upper_embed and lower_embed, "Each Rain embed visual must align to the surface its arrow contacted")
    await check_diagonal_landing(scene)
    scene.queue_free()
    await process_frame
    await check_raised_solid_ledge()
    print("ARCHER_RAIN_LOWER_PLATFORM failures: ", failures)
    quit(1 if failures else 0)

func check_diagonal_landing(scene: Node) -> void:
    var center := Vector2(795, 432)
    var offset := INF
    # At this offset, a rightward arrow crosses the platform before its floor landing.
    for candidate in range(100):
        seed(candidate)
        var sample := randf_range(-scene.RAIN_HALF_WIDTH, scene.RAIN_HALF_WIDTH)
        if sample > 42.0 and sample < 59.0:
            offset = sample
            seed(candidate)
            break
    check(is_finite(offset), "The diagonal test must sample a lower landing beside the platform")
    if not is_finite(offset):
        return
    scene.rain_jobs.append({"elapsed": 0.0, "delay": 0.0, "count": 4, "target": center, "direction": 1.0})
    scene._advance_rain_jobs(1.0)
    var falling_arrow: Node2D
    for child in scene.get_children():
        if "kind" in child and child.kind == "rain":
            falling_arrow = child
    check(is_instance_valid(falling_arrow), "The diagonal Rain job must launch an arrow")
    for _frame in range(120):
        await physics_frame
        if not is_instance_valid(falling_arrow):
            break
    var expected := Vector2(center.x + offset, 548.0)
    var found := false
    for child in scene.get_children():
        if child is AnimatedSprite2D and child.animation == "rain_embed" and child.global_position.distance_to(expected) < 1.0:
            found = true
    check(found, "A diagonal arrow must reach its projected lower landing even when it crosses over the upper platform")

func check_raised_solid_ledge() -> void:
    var arena = load("res://scenes/qa/characters/ClassSkillQA.tscn").instantiate()
    arena.initial_class = 2
    root.add_child(arena)
    current_scene = arena
    var archer = arena.active
    archer.body.global_position = Vector2(2480, 432)
    arena._add_practice_platform("OverheadLandingTest", 336.0, 1)
    archer.get_node("OverheadLandingTest").position.x = 2860.0
    await physics_frame
    await physics_frame

    archer.set_skill_aim(3, Vector2(100, 40), Vector2(2860, 530))
    archer._update_rain_target(0.0)
    check(archer.rain_valid and archer.rain_target.is_equal_approx(Vector2(2860, 432)),
        "Aiming inside the solid ledge snaps to its top under an overhead one-way platform")

    # The selected lower shelf ends at the solid right-hand rise near x2816.
    var center := Vector2(2780, 560)
    archer.set_skill_aim(3, Vector2(100, 40), center + Vector2.UP * 30.0)
    Input.action_press("qa_skill_3")
    await create_timer(0.95).timeout
    check(archer.rain_valid and archer.rain_target.is_equal_approx(center), "Rain keeps the center on the lower shelf")
    var lower_line := false
    var higher_line := false
    for segment: PackedVector2Array in archer.area_preview.landing_segments:
        for offset in segment:
            var point: Vector2 = archer.area_preview.to_global(offset)
            lower_line = lower_line or (point.x < 2816.0 and is_equal_approx(point.y, 560.0))
            higher_line = higher_line or (point.x > 2816.0 and is_equal_approx(point.y, 432.0))
    check(lower_line and higher_line, "Rain guides the cast onto both the lower shelf and the top of the adjacent solid ledge")

    seed(41)
    Input.action_release("qa_skill_3")
    var lower_embed := false
    var higher_embed := false
    for _frame in range(155):
        await physics_frame
        for child in archer.get_children():
            if child is AnimatedSprite2D and child.animation == "rain_embed":
                var point: Vector2 = child.global_position
                lower_embed = lower_embed or (point.x < 2816.0 and absf(point.y - 548.0) < 1.0)
                higher_embed = higher_embed or (point.x > 2816.0 and absf(point.y - 420.0) < 1.0)
    check(lower_embed and higher_embed, "A prepared Rain volley embeds arrows in the lower shelf and on top of the higher solid ledge")
    arena.queue_free()
