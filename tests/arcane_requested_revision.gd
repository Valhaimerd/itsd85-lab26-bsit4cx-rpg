extends SceneTree

var failures := 0

func check(ok: bool, message: String) -> void:
    if not ok:
        failures += 1
        push_error(message)

func _initialize() -> void:
    run.call_deferred()

func missile_count(qa: Node) -> int:
    var count := 0
    for child in qa.get_children():
        if child.get_script() == preload("res://scripts/arcane_missile.gd"):
            count += 1
    return count

func run() -> void:
    var qa = load("res://tests/fixtures/class_qa/ArcaneMageSkillQA.tscn").instantiate()
    root.add_child(qa)
    current_scene = qa
    await create_timer(0.3).timeout
    qa.set_physics_process(false)
    var enemy = qa.get_node("TestEnemy")
    qa._begin_arcane(1)
    qa.arcane_target = enemy
    qa._step_skill(1.0)
    qa._step_skill(0.5)
    check(missile_count(qa) == 0, "Holding a prepared Arcane Missiles cast must not fire")
    qa._release_arcane(1)
    check(qa.transition == "rogue_arcane_volley", "Release with a selected target starts the volley")
    for i in range(14):
        qa._step_skill(0.25)
    check(missile_count(qa) == 12, "An uninterrupted release must fire exactly twelve missiles")
    qa._cancel_arcane()
    qa.skill_cooldowns[1] = 0.0
    qa._begin_arcane(1)
    qa._step_skill(1.0)
    qa._release_arcane(1)
    check(qa.transition == "" and qa.skill_cooldowns[1] == 0.0, "No selected target cancels without firing or cooldown")
    qa._begin_arcane(2)
    qa._step_skill(1.0)
    qa.aiming_slots[2] = true
    qa._step_skill(5.1)
    check(qa.transition != "rogue_arcane_channel", "Beam must end after five seconds")
    check(not qa.aiming_slots[2], "A timed-out Beam must not keep blocking other actions")
    check(qa.BLINK_DISTANCE > 220.0, "Blink must travel farther than before")
    check(is_equal_approx(qa.BLINK_RADIUS * qa.BLINK_RADIUS, 10000.0 * 0.75), "Blink's circular area must be 75 percent of its previous area")
    qa.queue_free()
    await process_frame
    print("ARCANE_REQUESTED_REVISION failures: ", failures)
    quit(1 if failures else 0)
