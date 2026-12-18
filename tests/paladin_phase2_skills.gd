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
    var scene = load("res://tests/fixtures/class_qa/PaladinSkillQA.tscn").instantiate()
    root.add_child(scene)
    current_scene = scene
    await delay(0.4)
    var enemy = scene.get_node("TestEnemy")
    var ally = scene.living_allies[0]
    for cast in [[1, 0.3], [2, 0.4]]:
        scene._begin_paladin(cast[0])
        scene._step_skill(cast[1] - 0.02)
        check(scene.transition == "rogue_mace_raise", "Mace raise must respect the selected skill's cast duration")
        scene._step_skill(0.021)
        check(scene.transition == "rogue_mace_hold", "Mace hold should start at the selected skill's cast duration")
        await check_mace_formation(scene, cast[0])
        scene._cancel_active()
    var hud = scene.get_node("SkillHUD")
    var start: Vector2 = hud.right_controls.position + hud.buttons.skill1.frame.get_rect().get_center()
    hud.begin_pointer(42, start)
    await delay(0.15)
    var aim: Vector2 = enemy.global_position - scene.body.global_position
    var radius: float = hud._wheel_radius(start)
    var dead_zone := minf(12.0, radius * 0.2)
    var drag: Vector2 = start + aim.normalized() * (dead_zone + (radius - dead_zone) * aim.length() / scene.target_range_for_skill(1))
    hud.move_pointer(42, drag)
    await delay(0.8)
    var previous_hits: int = enemy.hits
    var hp_before: float = 50.0
    scene.test_health = hp_before
    hud.end_pointer(42, drag)
    await delay(0.5)
    check(enemy.hits == previous_hits + 1 and enemy.stun_left > 0.0 and enemy.stun_left <= 0.5 and scene.test_health == hp_before + 5.0,
        "Purge Heal must hit once, stun at most half a second, and heal Paladin for five")
    check(is_equal_approx(scene.recovery_cooldown_seconds, 4.0), "Purge Heal must queue a four-second cooldown")
    await delay(0.5)
    scene.skill_cooldowns[1] = 0.0
    Input.action_press("qa_skill_1")
    await delay(0.9)
    scene.target_selector_moved[1] = true
    scene.skill_aim[1] = Vector2(60, 0)
    scene.skill_world[1] = Vector2(2500, 520)
    previous_hits = enemy.hits
    hp_before = scene.test_health
    Input.action_release("qa_skill_1")
    await delay(0.5)
    check(enemy.hits == previous_hits and scene.test_health == hp_before and scene.skill_cooldowns[1] == 0.0, "Invalid Purge target must not spend cooldown or apply effects")
    Input.action_press("qa_skill_2")
    await delay(0.9)
    scene.target_selector_moved[2] = true
    scene.skill_aim[2] = Vector2(60, 0)
    scene.skill_world[2] = ally.global_position + Vector2(0, -40)
    Input.action_release("qa_skill_2")
    await delay(0.8)
    check(ally.oath_left > 0.0 and scene.self_oath_remaining == 0.0, "Divine Oath must empower the selected ally")
    check(scene.oath_cast_active and is_zero_approx(scene.skill_cooldowns[2]) and not scene._eligible(2), "Divine Oath stays active while the ally has its buff")
    ally.receive_test_damage(10.0)
    check(ally.health == 42.0 and is_equal_approx(ally.outgoing_test_damage(10.0), 11.0), "Empowered ally must receive QA damage reduction and increased damage")
    await delay(0.4)
    ally.oath_left = 0.01
    await delay(0.04)
    check(not scene.oath_cast_active and scene.skill_cooldowns[2] > 11.9, "Divine Oath starts its cooldown when the ally's buff expires")
    scene.skill_cooldowns[2] = 0.0
    Input.action_press("qa_skill_2")
    await delay(0.9)
    scene.target_selector_moved[2] = true
    scene.skill_aim[2] = Vector2(60, 0)
    scene.skill_world[2] = ally.global_position + Vector2(0, -40)
    Input.action_release("qa_skill_2")
    await delay(0.08)
    ally.alive = false
    await delay(0.5)
    check(ally.oath_left == 0.0 and scene.self_oath_remaining == 0.0 and scene.skill_cooldowns[2] == 0.0, "An ally invalidated before delivery must not be empowered or redirect to self")
    ally.alive = true
    await delay(0.3)
    scene.body.global_position = ally.global_position + Vector2(-100, 0)
    scene.body.velocity = Vector2.ZERO
    ally.health = 50.0
    Input.action_press("qa_skill_3")
    await delay(0.1)
    Input.action_release("qa_skill_3")
    await delay(2.2)
    check(ally.health == 54.0 and scene.banner_remaining > 0.0, "Banner must heal a nearby living ally on its timer")
    ally.global_position.x += 1000.0
    await delay(2.1)
    check(ally.health == 54.0, "Banner must not heal an ally outside its moving area")
    scene.banner_remaining = 0.02
    await delay(0.1)
    check(scene.banner_remaining == 0.0, "Banner expires")
    check(scene.skill_cooldowns[3] > 15.8, "Banner starts the full cooldown at expiration")
    var reset := InputEventKey.new()
    reset.pressed = true
    reset.physical_keycode = KEY_R
    scene._input(reset)
    check(scene.skill_cooldowns[1] == 0.0 and scene.living_allies[0].health == 50.0, "R must reset cooldowns and living allies")
    print("PALADIN_PHASE2_SKILLS failures: ", failures)
    quit(1 if failures else 0)

func check_mace_formation(scene: Node2D, slot: int) -> void:
    var formation: AnimatedSprite2D = scene.mace_fx
    check(is_instance_valid(formation), "The held cast must create a mace formation")
    if not is_instance_valid(formation):
        return
    var expected_action := &"purge_glow" if slot == 1 else &"oath_pulse"
    check(formation.animation == expected_action and formation.scale.x <= 1.0,
        "The held formation must use the selected skill and fit the mace head")
    var expected_anchors: Array[Vector2] = [
        Vector2(35, -85), Vector2(35, -85), Vector2(35, -84), Vector2(35, -84),
        Vector2(36, -84), Vector2(36, -85), Vector2(35, -85), Vector2(35, -85),
    ]
    for direction in [1, -1]:
        scene.target_selector_moved[slot] = true
        scene.skill_aim[slot] = Vector2(40 * direction, 0)
        scene.skill_world[slot] = scene.body.global_position + Vector2(100 * direction, -40)
        await physics_frame
        await physics_frame
        check(scene.facing == direction and formation.flip_h == (direction < 0), "The held formation must mirror with the cast aim")
        for frame in expected_anchors.size():
            scene.current.frame = frame
            var expected := expected_anchors[frame] * Vector2(direction, 1)
            check(formation.position.is_equal_approx(expected), "The formation must track the mace head on frame %d" % frame)
    scene.target_selector_moved[slot] = false
    scene.skill_aim[slot] = Vector2.ZERO
    scene.skill_world[slot] = Vector2.ZERO
    scene.facing = 1
    scene.current.flip_h = false
