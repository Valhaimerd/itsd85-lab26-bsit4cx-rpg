extends SceneTree

var failures := 0

func _initialize() -> void:
    run.call_deferred()

func check(condition: bool, message: String) -> void:
    if not condition:
        failures += 1
        push_error(message)

func wait(seconds: float) -> void:
    await create_timer(seconds).timeout

func find_embedded(enemy: Node) -> AnimatedSprite2D:
    for node in enemy.get_children():
        if node is AnimatedSprite2D and node.animation == &"throw_embed":
            return node
    return null

func check_contact_direction(scene: Node, velocity: Vector2, start: Vector2) -> void:
    var enemy = scene.get_node("TestEnemy")
    enemy.reset_fixture()
    for child in enemy.get_children():
        if child is AnimatedSprite2D:
            child.queue_free()
    var projectile = load("res://scripts/warrior_test_projectile.gd").new()
    scene.add_child(projectile)
    projectile.launch(scene, start, velocity, 0.0)
    await wait(0.27)
    var fx := find_embedded(enemy)
    if fx == null:
        check(false, "Thrown axe must create contact visual")
        return
    # Source image's exposed head points upper-left from its shaft.
    var source_head := Vector2(-1, -1)
    if fx.flip_h:
        source_head.x *= -1
    var oriented_head := source_head.rotated(fx.global_rotation).normalized()
    check(oriented_head.dot(velocity.normalized()) > 0.7, "Embedded axe head should face its direction of travel")

func run() -> void:
    var scene = load("res://tests/fixtures/class_qa/WarriorSkillQA.tscn").instantiate()
    root.add_child(scene)
    current_scene = scene
    await wait(0.3)
    scene.body.global_position = Vector2(410, 560)
    Input.action_press("qa_right")
    Input.action_press("qa_attack")
    await wait(0.2)
    check(scene.transition == "attack" and is_equal_approx(scene.body.velocity.x, scene.MOVE_SPEED * 0.5), "Basic attack movement should be half of normal speed")
    scene.wild_left = 3.0
    await wait(0.1)
    check(is_equal_approx(scene.body.velocity.x, 240.0), "Wild Charge should remove the basic attack movement penalty")
    scene.wild_left = 0.0
    scene.berserk_left = 3.0
    await wait(0.1)
    check(is_equal_approx(scene.body.velocity.x, 240.0), "Berserker should remove the basic attack movement penalty")
    scene.berserk_left = 0.0
    Input.action_release("qa_attack")
    Input.action_release("qa_right")
    await wait(0.9)
    scene.wild_left = 0.0

    Input.action_press("qa_right")
    Input.action_press("qa_skill_weapon")
    await wait(0.2)
    check(scene.transition == "skill_whirlwind" and is_equal_approx(scene.body.velocity.x, scene.MOVE_SPEED), "Whirlwind should retain normal movement speed")
    check(is_equal_approx(scene.current.speed_scale, 1.5), "Whirlwind body should play at 1.5x")
    var whirl: AnimatedSprite2D = scene.effect_nodes.get("whirl")
    check(whirl != null and whirl.scale.is_equal_approx(Vector2(2.6, 2.6)) and is_equal_approx(whirl.speed_scale, 1.5), "Whirlwind overlay should be 1.3x larger and play at 1.5x")
    scene.wild_left = 3.0
    await wait(0.1)
    check(is_equal_approx(scene.body.velocity.x, 240.0), "Whirlwind should inherit the Wild Charge speed increase")
    Input.action_release("qa_right")
    Input.action_release("qa_skill_weapon")
    await wait(0.3)
    check(is_equal_approx(scene.current.speed_scale, 1.0), "Whirlwind playback multiplier must not leak into idle")

    await check_contact_direction(scene, Vector2(500, 0), Vector2(600, 520))
    await check_contact_direction(scene, Vector2(-500, 0), Vector2(840, 520))
    scene.get_node("TestEnemy").rotation = 0.3
    await check_contact_direction(scene, Vector2(480, -100), Vector2(600, 540))
    if failures:
        print("WARRIOR_MOTION_FIXES failures: ", failures)
        quit(1)
    else:
        print("WARRIOR_MOTION_FIXES basic speed, Whirlwind movement/visuals and axe contact facing passed")
        quit(0)
