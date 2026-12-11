extends SceneTree

var failures := 0

func _initialize() -> void:
    run.call_deferred()

func check(condition: bool, message: String) -> void:
    if not condition:
        failures += 1
        push_error(message)

func run() -> void:
    var scene = load("res://tests/fixtures/class_qa/RogueSkillQA.tscn").instantiate()
    root.add_child(scene)
    current_scene = scene
    await create_timer(0.3).timeout
    var hud = scene.get_node("SkillHUD")
    if not hud.has_method("_wheel_radius"):
        check(false, "Targeted skills need a range-relative wheel")
    else:
        var start: Vector2 = hud.buttons.skill3.frame.position + Vector2(39, 39)
        hud.begin_pointer(21, start)
        var radius: float = hud._wheel_radius(start)
        var origin: Vector2 = scene.body.global_position + Vector2(0, -40)
        var edge: Vector2 = hud._world_point(start + Vector2(radius, 0), 3, 21)
        var diagonal: Vector2 = hud._world_point(start + Vector2.ONE.normalized() * radius * 2.0, 3, 21)
        check(absf(edge.distance_to(origin) - scene.TARGET_RANGE) < 0.01, "Wheel edge must reach the actual range")
        check(absf(diagonal.distance_to(origin) - scene.TARGET_RANGE) < 0.01, "Diagonal and over-drag must clamp to range")
        for direction in [Vector2.LEFT, Vector2.UP, Vector2.DOWN, Vector2(-1, 1).normalized()]:
            var point: Vector2 = hud._world_point(start + direction * radius, 3, 21)
            check(absf(point.distance_to(origin) - scene.TARGET_RANGE) < 0.01 and (point - origin).normalized().dot(direction) > 0.999, "All wheel directions must reach range without distortion")
        check(hud._world_point(start + Vector2(1, 0), 3, 21).distance_to(origin) < 0.01, "Center dead zone must not jump")
        var dead_zone: float = minf(12.0, radius * 0.2)
        var halfway: Vector2 = hud._world_point(start + Vector2((radius + dead_zone) * 0.5, 0), 3, 21)
        check(absf(halfway.distance_to(origin) - scene.TARGET_RANGE * 0.5) < 0.01, "Half of usable drag must reach half of skill range")
        scene.target_ranges[3] = 360.0
        check(absf(hud._world_point(start + Vector2(radius, 0), 3, 21).distance_to(origin) - 360.0) < 0.01, "Wheel must use the individual skill range")
        scene.target_ranges[3] = scene.TARGET_RANGE
        hud.end_pointer(21, start)
        await create_timer(0.1).timeout
    var enemy = scene.get_node("TestEnemy")
    scene.body.global_position = enemy.global_position + Vector2(-60, 0)
    scene.body.velocity = Vector2.ZERO
    scene.skill_cooldowns[1] = 0.0
    await create_timer(0.12).timeout
    check(scene._commit_skill(1, Vector2.ZERO, Vector2.ZERO), "Powder tap should commit")
    check(scene.transition == "rogue_powder" and enemy.stun_left <= 0.0, "Powder tap must start pickup without an immediate stun")
    check(hud.charge_bar.visible and hud.charge_bar.skill_icon.texture != null, "Tap must show the shared progress bar and icon")
    await create_timer(0.3).timeout
    check(enemy.stun_left <= 0.0, "Tap must wait for the release marker")
    await create_timer(0.3).timeout
    check(enemy.stun_left > 0.0, "Tap must stun at the release marker")
    for child in scene.get_children():
        if child.get_script() != null and child.get_script().resource_path == "res://scripts/rogue_test_projectile.gd":
            check(child.kind != "sack", "Tap must not spawn a sack projectile")
        if child is AnimatedSprite2D and child.animation == "powder_burst":
            check(child.scale.x > 5.0, "Burst must visibly cover the QA stun area")
    await create_timer(0.3).timeout
    enemy.reset_fixture()
    scene.skill_cooldowns[1] = 0.0
    check(scene._commit_skill(1, Vector2.ZERO, Vector2.ZERO), "A new tap must be available after recovery")
    await create_timer(0.15).timeout
    scene.cancel_skill()
    await create_timer(0.5).timeout
    check(enemy.stun_left <= 0.0, "Interrupting before delivery must prevent the burst")
    var second = scene.get_node("TestEnemy2")
    enemy.global_position = Vector2(900, 560)
    second.global_position = Vector2(900 + scene.POWDER_STUN_RADIUS + 1, 560)
    enemy.reset_fixture()
    second.reset_fixture()
    scene.powder_impact(enemy.global_position + Vector2(0, -40))
    check(enemy.stun_left > 0.0 and second.stun_left <= 0.0, "Powder must use its gameplay radius, not sprite size")
    print("ROGUE_WHEEL_POWDER failures: ", failures)
    quit(1 if failures else 0)
