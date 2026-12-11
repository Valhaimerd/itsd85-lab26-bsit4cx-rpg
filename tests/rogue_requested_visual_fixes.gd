extends SceneTree

var failures := 0

func _initialize() -> void:
    run.call_deferred()

func check(ok: bool, message: String) -> void:
    if not ok:
        failures += 1
        push_error(message)

func run() -> void:
    var scene = load("res://tests/fixtures/class_qa/RogueSkillQA.tscn").instantiate()
    root.add_child(scene)
    current_scene = scene
    await create_timer(0.3).timeout
    for direction in [Vector2.RIGHT, Vector2.LEFT]:
        scene.facing = 1 if direction.x > 0 else -1
        scene._release_daggers(direction)
        var shots: Array = []
        for child in scene.get_children():
            if child.get_script() != null and child.get_script().resource_path == "res://scripts/rogue_test_projectile.gd" and child.kind == "dagger":
                shots.append(child)
        check(shots.size() == 2, "Each attack must launch two daggers")
        if shots.size() == 2:
            var vertical_gap: float = shots[0].global_position.y - shots[1].global_position.y
            var vertical_divergence: float = shots[0].velocity.y - shots[1].velocity.y
            check(vertical_gap * vertical_divergence > 0.0, "Daggers must diverge without crossing in both directions")
        for shot in shots:
            shot.queue_free()
        await process_frame

    check(absf(scene.TARGET_RANGE - 240.0) < 0.01, "Target radius should match the marked approximately 240 scene pixels")
    scene.body.global_position = Vector2(410, 560)
    scene.body.velocity = Vector2.ZERO
    await create_timer(0.1).timeout
    var target = scene.get_node("TestEnemy")
    target.global_position = scene.body.global_position + Vector2(239, 0)
    check(scene._target_at(target.global_position + Vector2(0, -40)) == target, "An enemy just inside the target radius must be selectable")
    target.global_position = scene.body.global_position + Vector2(241, 0)
    check(scene._target_at(target.global_position + Vector2(0, -40)) == null, "An enemy outside the target radius must not be selectable")
    target.global_position = Vector2(720, 560)
    var swipe_start: Vector2 = scene.body.global_position
    Input.action_press("qa_skill_weapon")
    await create_timer(0.07).timeout
    check(absf(scene.aim_pointer.length - 130.0) < 0.01, "Swipe pointer must match its unobstructed dash distance")
    Input.action_release("qa_skill_weapon")
    await create_timer(0.06).timeout
    var swipe_found := false
    for child in scene.body.get_children():
        if child is AnimatedSprite2D and child.animation == "swipe_fx":
            swipe_found = true
            check(child.scale.is_equal_approx(Vector2(3, 3)), "Swipe effect must be 1.5 times its old display size")
    check(swipe_found, "Swipe effect must be present")
    await create_timer(0.35).timeout
    check(absf(absf(scene.body.global_position.x - swipe_start.x) - scene.aim_pointer.length) < 2.0, "Swipe pointer length must match the unobstructed displacement")

    target.apply_root(2.0)
    var root_visual := target.get_node_or_null("SharedRootAppearance") as AnimatedSprite2D
    check(root_visual != null and root_visual.position.y <= -48.0, "Shadowstep must attach the raised shared root effect")
    await create_timer(0.9).timeout
    check(is_instance_valid(root_visual) and root_visual.frame == 7 and not root_visual.is_playing(),
        "Shadowstep must hold the shared root's final frame during the effect")

    scene.qa_poison_chance = 0.0
    scene.body.global_position = target.global_position + Vector2(-70, 0)
    scene.body.velocity = Vector2.ZERO
    await create_timer(0.1).timeout
    scene.skill_cooldowns[3] = 0.0
    check(scene._commit_skill(3, Vector2.RIGHT, target.global_position + Vector2(0, -40)), "Mutilate should start against an in-range enemy")
    await create_timer(0.4).timeout
    var cross_found := false
    for child in scene.get_children():
        if child is AnimatedSprite2D and child.animation == "mutilate_x":
            cross_found = true
            check(child.scale.is_equal_approx(Vector2(2.6, 2.6)), "Mutilate cross must be 1.3 times its old display size")
    check(cross_found, "Mutilate contact effect must be present")
    print("ROGUE_REQUESTED_VISUAL_FIXES failures: ", failures)
    quit(1 if failures else 0)
