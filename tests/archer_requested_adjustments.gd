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
    check(scene.arrows == 16, "Archer must start with sixteen arrows")
    check(scene.RAIN_RANGE == 720.0, "Rain targeting range must increase by 1.5 times")
    check(scene.ARROW_SPEED == scene.ARROW_MAX_SPEED, "Barrage must use the speed of a full-charge arrow")
    check(hud.buttons.skill1.timer.get_theme_font_size("font_size") > 14 and hud.buttons.skill1.timer.position.y < hud.buttons.skill1.frame.position.y + 40, "Cooldown text must be larger and centered")
    if not scene.has_method("_advance_ammo") or not scene.has_method("_activate_power_shot") or not scene.has_method("_advance_power"):
        check(false, "Ammo recovery and timed Power Shot lifecycle must be implemented")
        print("ARCHER_REQUESTED_ADJUSTMENTS failures: ", failures)
        quit(1)
        return
    scene.arrows = 0
    scene.ammo_recharge_elapsed = 0.0
    scene._advance_ammo(3.99)
    check(scene.arrows == 0, "An arrow must not regenerate before 4 seconds")
    scene._advance_ammo(0.02)
    check(scene.arrows == 1, "One arrow must regenerate after 4 seconds")
    scene._advance_ammo(100.0)
    check(scene.arrows == 16 and scene.ammo_recharge_elapsed == 0.0, "Ammo must stop and discard unused recharge at the cap")
    scene.fire_archer_arrow(Vector2.RIGHT, "barrage")
    var barrage_speed_ok := false
    for child in scene.get_children():
        if child.get_script() != null and child.get_script().resource_path == "res://scripts/archer_test_projectile.gd" and child.kind == "barrage":
            barrage_speed_ok = absf(child.launch_velocity.length() - scene.ARROW_MAX_SPEED) < 0.01
            child.queue_free()
    check(barrage_speed_ok, "Actual Barrage projectile must match fully charged bow speed")
    scene.rain_jobs.append({"elapsed": 0.0, "delay": 0.0, "count": 0, "target": Vector2(410, 560), "direction": 1})
    scene._advance_rain_jobs(0.01)
    var rain_speed_ok := false
    for child in scene.get_children():
        if child.get_script() != null and child.get_script().resource_path == "res://scripts/archer_test_projectile.gd" and child.kind == "rain":
            rain_speed_ok = absf(child.launch_velocity.length() - scene.ARROW_MAX_SPEED) < 0.01
            child.queue_free()
    scene.rain_jobs.clear()
    check(rain_speed_ok, "Actual falling Rain arrow must match fully charged bow speed")
    scene._activate_power_shot()
    check(scene.prepared_arrows == 5 and scene.power_remaining > 14.9 and is_instance_valid(scene.active_fx), "Power Shot must own the former Barrage effect for 15 seconds")
    var buff_effect = scene.active_fx
    scene._begin_aim(2)
    scene.cancel_skill()
    check(scene.active_fx == buff_effect and scene.prepared_arrows == 5, "Starting or cancelling Barrage must not remove the active Power Shot indicator")
    scene._advance_power(14.99)
    check(scene.prepared_arrows == 5 and scene.power_remaining > 0.0, "Power Shot must remain active until fifteen seconds")
    scene._activate_power_shot()
    check(scene.power_remaining < 0.02 and is_zero_approx(scene.skill_cooldowns[1]), "Active Power Shot blocks recasting and holds the cooldown at zero")
    scene._advance_power(0.02)
    check(scene.prepared_arrows == 0 and not is_instance_valid(scene.active_fx), "Power Shot must expire and remove its active effect")
    check(is_equal_approx(scene.skill_cooldowns[1], 10.0), "Power Shot starts its full cooldown on expiration")
    scene._begin_aim(2)
    check(not is_instance_valid(scene.active_fx), "Barrage alone must not create the Power Shot buff effect")
    scene.cancel_skill()
    await create_timer(0.1).timeout
    Input.action_press("qa_kick")
    await create_timer(0.37).timeout
    var kick_fx_found := false
    for child in scene.get_children():
        if child is AnimatedSprite2D and child.animation == "kick_motion":
            kick_fx_found = child.scale.x >= 3.0
    Input.action_release("qa_kick")
    check(kick_fx_found, "Kick motion effect must be enlarged and visible at the strike")
    print("ARCHER_REQUESTED_ADJUSTMENTS failures: ", failures)
    quit(1 if failures else 0)
