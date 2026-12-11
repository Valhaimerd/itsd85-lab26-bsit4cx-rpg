extends SceneTree

var failures := 0

func _initialize() -> void:
    run.call_deferred()

func check(condition: bool, message: String) -> void:
    if not condition:
        failures += 1
        push_error(message)

func pause_for(seconds: float) -> void:
    await create_timer(seconds).timeout

func run() -> void:
    var scene = load("res://tests/fixtures/class_qa/WarriorSkillQA.tscn").instantiate()
    root.add_child(scene)
    current_scene = scene
    var hud = scene.get_node("SkillHUD")
    await pause_for(0.3)
    var stick: TextureRect = hud.bases.attack
    check(stick.size.x < 170 and stick.position.x < 1080 and stick.position.y < 540, "Attack joystick must be smaller and further from the edges")
    for slot in hud.slots:
        check(not stick.get_rect().intersects(slot.frame.get_rect()), "Attack joystick must not overlap a skill target")

    var charge_bar = hud.get("charge_bar")
    if charge_bar == null:
        check(false, "Screen-fixed charge bar is missing")
    Input.action_press("qa_skill_1")
    await pause_for(0.35)
    check(scene.throw_aiming and scene.throw_charge > 0.15 and scene.throw_charge < 0.7, "Holding Throw Weapon must charge continuously")
    if charge_bar != null:
        check(charge_bar.visible, "Charge bar must appear during aim")
        check(charge_bar.position == Vector2(558, 589), "Charge bar must use the same screen position regardless of player location")
        var screen_position: Vector2 = charge_bar.get_global_transform().origin
        scene.body.global_position.x = 1800
        await pause_for(0.15)
        check(charge_bar.get_global_transform().origin.is_equal_approx(screen_position), "Charge bar must stay fixed when camera follows player")
        check(hud.charge_fill.size.x > 0 and hud.charge_fill.size.x < hud.charge_track.size.x, "Charge bar must display partial progress")
    await pause_for(0.8)
    check(is_equal_approx(scene.throw_charge, 1.0) and scene.throw_aiming, "Full charge must remain held until release")
    if charge_bar != null:
        check(is_equal_approx(hud.charge_fill.size.x, hud.charge_track.size.x), "Charge bar must be full at maximum charge")
    Input.action_release("qa_skill_1")
    await pause_for(0.08)
    check(scene.transition == "skill_throw", "Releasing charge must commit the throw")
    if charge_bar != null:
        check(charge_bar.visible and charge_bar.modulate.a < 1.0, "Charge bar must fade after release")
    var original_facing: int = scene.facing
    var center: Vector2 = stick.position + stick.size / 2.0
    hud.begin_pointer(11, center + Vector2(-45, 0))
    await pause_for(0.14)
    check(scene.transition == "skill_throw" and scene.facing == original_facing, "Aiming the next attack must not flip the throw in progress")
    await pause_for(0.85)
    check(scene.transition == "attack" and scene.facing == -1, "Holding the attack stick during a throw must begin attacking in the aimed direction after recovery")
    hud.end_pointer(11, center)
    await pause_for(0.9)
    check(scene.transition != "attack", "Released attack stick must not start extra attacks")

    scene.skill_cooldowns[1] = 0.0
    Input.action_press("qa_skill_1")
    await pause_for(0.12)
    Input.action_release("qa_skill_1")
    await pause_for(0.08)
    hud.begin_pointer(12, center + Vector2(45, 0))
    await pause_for(0.1)
    hud.end_pointer(12, center)
    await pause_for(0.9)
    check(scene.transition != "attack", "Attack released before throw recovery must not start later")

    scene.skill_cooldowns[1] = 0.0
    Input.action_press("qa_skill_1")
    await pause_for(0.15)
    scene.cancel_skill()
    Input.action_release("qa_skill_1")
    await pause_for(0.1)
    if charge_bar != null:
        check(charge_bar.visible and charge_bar.modulate.a < 1.0, "Canceled charge must fade the bar")
        await pause_for(0.7)
        check(not charge_bar.visible, "Canceled charge must finish fading")
    check(scene.transition != "skill_throw", "Canceled charge must not launch a throw")

    if failures:
        print("WARRIOR_ATTACK_CHARGE_UI failures: ", failures)
        quit(1)
    else:
        print("WARRIOR_ATTACK_CHARGE_UI held attack, queued direction, layout, screen-fixed charge and cancellation passed")
        quit(0)
