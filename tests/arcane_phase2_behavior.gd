extends SceneTree

var failures := 0

func check(ok: bool, message: String) -> void:
    if not ok:
        failures += 1
        push_error(message)

func _initialize() -> void:
    run.call_deferred()

func run() -> void:
    var qa = load("res://tests/fixtures/class_qa/ArcaneMageSkillQA.tscn").instantiate()
    root.add_child(qa)
    current_scene = qa
    await create_timer(0.3).timeout
    var first = qa.get_node("TestEnemy")
    var second = qa.get_node("TestEnemy2")
    qa._begin_arcane(0)
    qa.transition = "rogue_arcane_hold"
    qa.arcane_target = first
    var hits: int = first.hits
    qa._release_arcane(0)
    check(first.hits == hits + 2 and qa.skill_cooldowns[0] > 0.0, "Blast directly hits selected enemy and triggers Fissile")
    qa._cancel_arcane()
    qa.fissile_cooldown = 0.0
    first.global_position = Vector2(800, 560)
    qa._begin_arcane(1)
    qa.arcane_target = first
    qa._launch_arcane_missile()
    var missile: Node
    for child in qa.get_children():
        if child.get_script() == preload("res://scripts/arcane_missile.gd"):
            missile = child
    qa._cancel_arcane()
    check(is_instance_valid(missile), "Missile continues after channel cancellation")
    await create_timer(1.0).timeout
    check(first.hits > hits + 2, "Launched missile reaches the selected enemy")
    qa.body.global_position = Vector2(850, 560)
    qa.facing = 1
    first.global_position = Vector2(960, 560)
    second.global_position = Vector2(1140, 560)
    await physics_frame
    qa.fissile_cooldown = 3.0
    var before_first: int = first.hits
    var before_second: int = second.hits
    qa._beam_tick()
    check(first.hits == before_first + 1 and second.hits == before_second, "Beam damages enemies before the wall but not behind it")
    qa._begin_arcane(2)
    qa.transition = "rogue_arcane_channel"
    qa._update_beam_visual()
    check(is_instance_valid(qa.beam_line) and qa.beam_line.get_point_count() == 2, "Beam uses the approved animated segment along its gameplay path")
    qa._cancel_arcane()
    qa.body.global_position = Vector2(950, 560)
    var dest: Vector2 = qa._blink_destination(Vector2.RIGHT)
    check(dest.x > 950 and dest.x < 1020 and qa._blink_clear(dest), "Blink stops at a clear position before the obstacle")
    qa.arcane_stunned = true
    check(not qa._eligible(3), "Stunned player cannot Blink")
    qa.arcane_stunned = false
    qa.arcane_rooted = true
    check(qa._eligible(3), "Rooted player may Blink")
    qa.arcane_rooted = false
    qa.body.global_position = Vector2(410, 560)
    qa.body.velocity = Vector2.ZERO
    await create_timer(0.2).timeout
    qa.set_attack_aim(Vector2.RIGHT)
    Input.action_press("qa_attack")
    Input.action_press("qa_right")
    await create_timer(0.3).timeout
    qa.set_attack_aim(Vector2.LEFT)
    await create_timer(1.2).timeout
    check(qa.transition == "attack" and qa.attack_facing == -1 and qa.current.flip_h, "Moving held staff attacks redirect on the next strike")
    Input.action_release("qa_attack")
    Input.action_release("qa_right")
    qa.queue_free()
    await process_frame
    print("ARCANE_PHASE2_BEHAVIOR failures: ", failures)
    quit(1 if failures else 0)
