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
    var scene = load("res://tests/fixtures/class_qa/WarriorSkillQA.tscn").instantiate()
    root.add_child(scene)
    current_scene = scene
    var hud = scene.get_node("SkillHUD")
    await delay(0.3)
    var fixed_position: Vector2 = hud.charge_bar.position
    scene.body.global_position.x = 900
    await delay(0.1)
    Input.action_press("qa_skill_1")
    await delay(0.3)
    check(hud.charge_bar.visible and hud.charge_bar.position == fixed_position, "Charge bar must stay at a fixed UI position for every player position")
    check(hud.get("charge_icon") != null and hud.charge_icon.texture == hud.slots[1].icon.texture, "Charge bar must display Throw Weapon's icon")
    check(hud.slots[1].get("highlight") != null and hud.slots[1].highlight.visible, "Held skill button must be highlighted")
    Input.action_release("qa_skill_1")
    await delay(0.1)
    var partial_width: float = hud.charge_fill.size.x
    check(hud.charge_bar.visible and hud.charge_bar.modulate.a < 1.0, "Released partial charge must fade rather than disappear")
    check(hud.charge_fill.color.r > hud.charge_fill.color.g, "An incomplete release must not turn green")
    await delay(0.25)
    check(is_equal_approx(hud.charge_fill.size.x, partial_width), "Released charge must freeze at its last progress")
    await delay(0.5)
    check(not hud.charge_bar.visible, "Released charge must disappear after its short fade")
    await delay(0.3)

    scene.skill_cooldowns[1] = 0.0
    Input.action_press("qa_skill_1")
    await delay(1.1)
    check(hud.charge_fill.color.g > hud.charge_fill.color.r, "Full charge must turn green")
    check(hud.charge_bar.visible and is_equal_approx(hud.charge_bar.modulate.a, 1.0), "Full charge must stay visible while held")
    await delay(0.7)
    check(hud.charge_bar.visible and is_equal_approx(hud.charge_bar.modulate.a, 1.0), "Full charge must remain visible beyond the fade duration while held")
    check(hud.slots[1].highlight.visible, "Held skill must stay highlighted at full charge")
    Input.action_release("qa_skill_1")
    await delay(0.1)
    check(hud.charge_bar.visible and hud.charge_bar.modulate.a < 1.0, "Full charge must start fading on release")
    await delay(0.8)
    check(not hud.charge_bar.visible, "Full charge must finish fading after release")
    await delay(0.1)

    Input.action_press("qa_skill_3")
    await delay(0.08)
    Input.action_release("qa_skill_3")
    await delay(0.3)
    check(hud.charge_bar.visible and hud.charge_icon.texture == hud.slots[3].icon.texture, "Berserker wind-up must show its own icon")
    check(hud.slots[3].highlight.visible and hud.charge_fill.size.x > 0.0, "Berserker channel must highlight and advance after tap")
    await delay(1.75)
    check(hud.charge_fill.color.g > hud.charge_fill.color.r, "Completed Berserker wind-up must turn green")
    await delay(0.8)
    check(not hud.charge_bar.visible and not hud.slots[3].highlight.visible, "Berserker bar and highlight must clear after completion")

    Input.action_press("qa_skill_2")
    await delay(0.08)
    Input.action_release("qa_skill_2")
    await delay(0.2)
    check(hud.charge_bar.visible and hud.charge_icon.texture == hud.slots[2].icon.texture, "Wild Charge activation must use the same bar and its icon")
    await delay(0.7)
    check(hud.charge_fill.color.g > hud.charge_fill.color.r, "Completed Wild Charge activation must turn green")
    await delay(0.7)
    scene.skill_cooldowns[2] = 0.0
    Input.action_press("qa_skill_2")
    await delay(1.0)
    check(scene.wild_left > 0.0 and hud.charge_bar.visible and is_equal_approx(hud.charge_bar.modulate.a, 1.0), "Completed tap-skill wind-up must remain visible if its control is held")
    await delay(0.8)
    check(hud.charge_bar.visible and is_equal_approx(hud.charge_bar.modulate.a, 1.0), "Completed wind-up must remain visible until its held control is released")
    Input.action_release("qa_skill_2")
    await delay(0.1)
    check(hud.charge_bar.visible and hud.charge_bar.modulate.a < 1.0, "Completed wind-up must begin fading after its control is released")
    scene.skill_cooldowns[1] = 0.0
    Input.action_press("qa_skill_1")
    await delay(0.15)
    check(hud.charge_bar.visible and hud.charge_bar.modulate.a > 0.9 and hud.charge_icon.texture == hud.slots[1].icon.texture, "A new charge must replace an earlier fading phase immediately")
    scene.cancel_skill()
    Input.action_release("qa_skill_1")
    await delay(0.1)
    var canceled_width: float = hud.charge_fill.size.x
    check(hud.charge_bar.visible and hud.charge_fill.color.r > hud.charge_fill.color.g, "Canceling early must fade the partial charge without showing completion")
    await delay(0.2)
    check(is_equal_approx(hud.charge_fill.size.x, canceled_width), "Canceled charge progress must remain frozen while fading")

    Input.action_press("qa_skill_1")
    await delay(1.1)
    scene.cancel_skill()
    await delay(0.1)
    check(Input.is_action_pressed("qa_skill_1") and hud.charge_bar.fading and hud.charge_fill.color.g > hud.charge_fill.color.r, "Canceling a full charge must fade immediately and retain its green completion")
    Input.action_release("qa_skill_1")
    await delay(0.7)

    Input.action_press("qa_skill_1")
    await delay(0.15)
    scene.skill_cooldowns[2] = 0.0
    Input.action_press("qa_skill_2")
    await delay(0.1)
    Input.action_release("qa_skill_2")
    check(scene.throw_aiming and scene.transition != "skill_wild" and hud.charge_icon.texture == hud.slots[1].icon.texture, "Another skill must not replace the active charge or corrupt its progress")
    Input.action_press("qa_down")
    await delay(0.1)
    Input.action_release("qa_down")
    Input.action_release("qa_skill_1")
    check(not scene.throw_aiming and hud.charge_bar.fading, "Being downed must cancel and fade an unfinished charge")

    if failures:
        print("WARRIOR_SHARED_PROGRESS_UI failures: ", failures)
        quit(1)
    else:
        print("WARRIOR_SHARED_PROGRESS_UI fixed position, icons, highlight, progress and fade passed")
        quit(0)
