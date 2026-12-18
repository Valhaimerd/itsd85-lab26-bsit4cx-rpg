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
    var scene = load("res://tests/fixtures/class_qa/RogueSkillQA.tscn").instantiate()
    root.add_child(scene)
    current_scene = scene
    await delay(0.3)
    var enemy = scene.get_node("TestEnemy")
    var second = scene.get_node("TestEnemy2")
    enemy.global_position = Vector2(620, 560)

    Input.action_press("qa_aim_right")
    Input.action_press("qa_skill_2")
    await delay(0.7)
    Input.action_release("qa_skill_2")
    Input.action_release("qa_aim_right")
    await delay(0.12)
    check(enemy.root_left > 0.0, "Keyboard directional selection must target and root the dummy")

    enemy.reset_fixture()
    scene.skill_cooldowns[2] = 0.0
    scene.body.global_position = Vector2(410, 560)
    scene.body.velocity = Vector2.ZERO
    await delay(0.12)
    var hud = scene.get_node("SkillHUD")
    var skill_point: Vector2 = hud.right_controls.position + hud.buttons.skill2.frame.get_rect().get_center()
    var distance: float = enemy.global_position.distance_to(scene.body.global_position)
    var radius: float = hud._wheel_radius(skill_point)
    var dead_zone: float = minf(12.0, radius * 0.2)
    var hud_target: Vector2 = skill_point + Vector2.RIGHT * (dead_zone + (radius - dead_zone) * distance / scene.TARGET_RANGE)
    hud.begin_pointer(9, skill_point)
    await delay(0.05)
    hud.move_pointer(9, hud_target)
    hud.end_pointer(9, hud_target)
    await delay(0.12)
    check(enemy.root_left > 0.0, "Dragging the HUD to an enemy must select it and root it")

    scene.body.global_position = Vector2(410, 560)
    scene.body.velocity = Vector2.ZERO
    scene.skill_cooldowns[1] = 0.0
    await delay(0.12)
    scene.set_skill_aim(1, Vector2(150, -30), enemy.global_position + Vector2(0, -35))
    Input.action_press("qa_skill_1")
    await delay(0.06)
    Input.action_release("qa_skill_1")
    await delay(1.6)
    check(enemy.stun_left > 0.0, "Dragged powder must launch a sack and stun at actual contact")

    enemy.reset_fixture()
    scene.skill_cooldowns[0] = 0.0
    scene.skill_cooldowns[2] = 0.0
    scene.body.global_position = Vector2(410, 560)
    scene.body.velocity = Vector2.ZERO
    await delay(0.1)
    scene._commit_skill(0, Vector2.RIGHT, Vector2.ZERO)
    await delay(0.08)
    scene.set_skill_aim(2, Vector2(200, 0), enemy.global_position + Vector2(0, -40))
    Input.action_press("qa_skill_2")
    await delay(0.04)
    Input.action_release("qa_skill_2")
    await delay(0.04)
    second.global_position = enemy.global_position
    enemy.global_position = Vector2(2000, 560)
    await delay(0.25)
    check(second.root_left == 0.0 and scene.skill_cooldowns[2] == 0.0, "A queued skill must not retarget when its selected enemy moves away")

    enemy.global_position = Vector2(1190, 560)
    second.global_position = Vector2(1600, 560)
    scene.body.global_position = Vector2(960, 560)
    scene.body.velocity = Vector2.ZERO
    scene.skill_cooldowns[3] = 0.0
    scene.test_health = 50.0
    await delay(0.12)
    var hits_before: int = enemy.hits
    check(scene._commit_skill(3, Vector2.RIGHT, enemy.global_position + Vector2(0, -40)), "Mutilate should accept a valid target beyond the wall")
    await delay(1.2)
    check(enemy.hits == hits_before and scene.test_health == 50.0 and scene.body.global_position.x < 1020.0, "A blocked Mutilate must not pass the wall, strike or heal")

    scene.queue_free()
    await process_frame
    await check_elevated_casts()
    print("ROGUE_PHASE2_TARGETING failures: ", failures)
    quit(1 if failures else 0)

func check_elevated_casts() -> void:
    var stage = load("res://scenes/stages/Stage1/Stage1QA.tscn").instantiate()
    root.add_child(stage)
    current_scene = stage
    assert(stage.activate_character(1))
    var rogue = stage.player
    var enemy = preload("res://scripts/rogue_test_enemy.gd").new()
    stage.add_child(enemy)
    enemy.attach_qa(rogue)
    await physics_frame

    await check_airborne_aim(rogue, enemy)

    reset_cast(rogue, enemy, Vector2(7440, 1279), Vector2(7500, 1280))
    await land(rogue)
    enemy.facing_direction = -1
    check(rogue._candidate_valid(2, enemy.global_position + Vector2(0, -40)),
        "Grounded Shadowstep must be eligible for buffering")
    check(rogue._commit_skill(2, Vector2.RIGHT, enemy.global_position + Vector2(0, -40)),
        "Grounded Rogue must be able to Shadowstep uphill")
    var arrival: Vector2 = rogue.body.global_position
    check(is_equal_approx(arrival.x, 7570.0) and arrival.y < 1250.0 and enemy.root_left > 0.0,
        "Uphill Shadowstep must arrive behind the target above the embedded position")
    for frame in range(8):
        await physics_frame
    check(rogue.body.is_on_floor() and rogue.body.global_position.distance_to(arrival) < 3.0,
        "Uphill Shadowstep must arrive at supporting ground")

    reset_cast(rogue, enemy, Vector2(7490, 1279), Vector2(7550, 1242))
    await land(rogue)
    enemy.facing_direction = 1
    check(rogue._commit_skill(2, Vector2.RIGHT, enemy.global_position + Vector2(0, -40)),
        "Grounded Shadowstep can still arrive behind an elevated target")
    check(rogue.body.global_position.is_equal_approx(Vector2(7480, 1242)),
        "Downhill Shadowstep must allow a clear airborne arrival behind the target")
    await delay(0.4)
    check(rogue.body.global_position.y > 1270.0 and rogue.body.is_on_floor(), "Downhill arrival must resume normal gravity")

    var wall := add_obstacle(stage, Vector2(1190, 1200), Vector2(34, 160))
    await physics_frame
    reset_cast(rogue, enemy, Vector2(1000, 1279), Vector2(1120, 1280))
    await land(rogue)
    enemy.facing_direction = -1
    check(rogue._commit_skill(2, Vector2.RIGHT, enemy.global_position + Vector2(0, -40)),
        "A blocked space behind the enemy must permit its clear position as fallback")
    check(rogue.body.global_position.is_equal_approx(enemy.global_position) and enemy.root_left > 0.0,
        "Shadowstep must arrive at the enemy without entering the wall")
    wall.position.x = 1155.0
    wall.get_child(0).shape.size.x = 112.0
    await physics_frame
    reset_cast(rogue, enemy, Vector2(1000, 1279), Vector2(1120, 1280))
    await land(rogue)
    check(not rogue._commit_skill(2, Vector2.RIGHT, enemy.global_position + Vector2(0, -40))
        and rogue.skill_cooldowns[2] == 0.0 and enemy.root_left == 0.0,
        "Blocked Shadowstep destinations must cancel without cooldown or root")
    wall.queue_free()
    await physics_frame

    var platform := add_obstacle(stage, Vector2(1240, 1115), Vector2(120, 10))
    platform.add_to_group("qa_drop_platform")
    platform.get_child(0).one_way_collision = true
    await physics_frame
    reset_cast(rogue, enemy, Vector2(1080, 1279), Vector2(1240, 1110))
    await land(rogue)
    enemy.facing_direction = -1
    var hits_before: int = enemy.hits
    check(rogue._commit_skill(3, Vector2.RIGHT, enemy.global_position + Vector2(0, -40)),
        "Mutilate must accept an elevated enemy when Rogue starts on the ground")
    await delay(0.85)
    check(enemy.hits == hits_before + 1 and is_equal_approx(rogue.test_health, 54.0),
        "Mutilate must dash up into strike range and heal once")
    platform.queue_free()
    await physics_frame

    reset_cast(rogue, enemy, Vector2(1000, 1279), Vector2(1120, 1060))
    await land(rogue)
    check(not rogue._commit_skill(2, Vector2.RIGHT, enemy.global_position + Vector2(0, -40))
        and not rogue._commit_skill(3, Vector2.RIGHT, enemy.global_position + Vector2(0, -40)),
        "Both skills must count vertical distance toward the 240-unit target range")
    var paladin: Node = stage.create_party_actor(3, false)
    paladin.body.global_position = Vector2(1000, 1050)
    await physics_frame
    check(not paladin.body.is_on_floor() and not paladin._eligible(2) and not paladin._eligible(3),
        "Classes inheriting Rogue's controller must keep their existing grounded casts")
    stage.queue_free()
    await process_frame

func check_airborne_aim(rogue: Node, enemy: Node2D) -> void:
    reset_cast(rogue, enemy, Vector2(1000, 1160), Vector2(1120, 1280))
    await delay(0.06)
    var air_point := enemy.global_position + Vector2(0, -40)
    for slot in [2, 3]:
        check(not rogue._candidate_valid(slot, air_point)
            and not rogue._commit_skill(slot, Vector2.RIGHT, air_point, enemy), "An airborne Rogue cannot buffer or commit slot %d" % slot)
    rogue.cancel_skill()
    reset_cast(rogue, enemy, Vector2(1000, 1279), Vector2(1120, 1280))
    await land(rogue)
    var point := enemy.global_position + Vector2(0, -40)
    var hits_before: int = enemy.hits
    rogue.set_skill_aim(2, Vector2(100, 0), point)
    Input.action_press("qa_skill_2")
    await delay(0.08)
    check(rogue.target_cursor.visible, "Grounded Shadowstep can show its aiming guide")
    Input.action_press("qa_jump")
    await delay(0.10)
    Input.action_release("qa_jump")
    check(not rogue.body.is_on_floor(), "The Rogue fixture must have left the floor")
    check(not rogue.target_cursor.visible and not rogue.range_preview.visible, "Jumping clears a held Shadowstep aim")
    Input.action_release("qa_skill_2")
    await delay(0.06)
    check(enemy.root_left == 0.0 and rogue.skill_cooldowns[2] == 0.0, "Releasing Shadowstep in the air has no effect or cooldown")

    rogue.set_skill_aim(3, Vector2(100, 0), point)
    Input.action_press("qa_skill_3")
    await delay(0.08)
    check(not rogue.target_cursor.visible and not rogue._candidate_valid(3, point), "Airborne Mutilate cannot display or buffer a target")
    await land(rogue)
    rogue.set_skill_aim(3, Vector2(100, 0), point)
    Input.action_release("qa_skill_3")
    await delay(0.12)
    check(rogue.skill_cooldowns[3] == 0.0 and enemy.hits == hits_before and rogue.active_slot == -1,
        "An airborne Mutilate press cannot cast after landing (slot %d, cooldown %.2f, hits %d)" % [rogue.active_slot, rogue.skill_cooldowns[3], enemy.hits - hits_before])
    rogue.set_skill_aim(3, Vector2(100, 0), point)
    Input.action_press("qa_skill_3")
    await delay(0.06)
    check(rogue.target_cursor.visible, "A fresh grounded press must restore Mutilate aiming")
    Input.action_release("qa_skill_3")
    await delay(0.85)
    check(enemy.hits == hits_before + 1 and rogue.skill_cooldowns[3] > 0.0,
        "Mutilate must hit and cool down after a fresh grounded cast")
    rogue.cancel_skill()

func land(rogue: Node) -> void:
    for frame in range(90):
        await physics_frame
        if rogue.body.is_on_floor():
            return
    check(false, "The Rogue fixture must land before checking a grounded cast")

func reset_cast(rogue: Node, enemy: Node2D, origin: Vector2, target: Vector2) -> void:
    enemy.reset_fixture()
    enemy.global_position = target
    rogue.body.global_position = origin
    rogue.body.velocity = Vector2.ZERO
    rogue.skill_cooldowns.fill(0.0)
    rogue.test_health = 50.0

func add_obstacle(stage: Node, at: Vector2, size: Vector2) -> StaticBody2D:
    var obstacle := StaticBody2D.new()
    var collider := CollisionShape2D.new()
    var shape := RectangleShape2D.new()
    shape.size = size
    collider.shape = shape
    obstacle.add_child(collider)
    obstacle.position = at
    stage.add_child(obstacle)
    return obstacle
