extends SceneTree

var failures := 0

func _initialize() -> void:
    run.call_deferred()

func check(ok: bool, message: String) -> void:
    if not ok:
        failures += 1
        push_error(message)

func run() -> void:
    var qa = load("res://tests/fixtures/class_qa/PriestSkillQA.tscn").instantiate()
    root.add_child(qa)
    current_scene = qa
    await create_timer(0.3).timeout

    Input.action_press("qa_skill_weapon")
    await create_timer(0.12).timeout
    check(qa.transition == "rogue_priest_prepare", "Holding Radiant Burst begins preparation")
    Input.action_release("qa_skill_weapon")
    await create_timer(0.1).timeout
    check(qa.active_slot == -1 and qa.skill_cooldowns[0] == 0.0, "Short Radiant Burst release cancels")

    qa.test_health = 40.0
    Input.action_press("qa_skill_weapon")
    await create_timer(1.0).timeout
    check(qa.transition == "rogue_priest_hold", "Full Radiant Burst waits for release")
    check(qa.get_node("SkillHUD").charge_bar.visible, "Full cast progress remains visible while held")
    Input.action_release("qa_skill_weapon")
    await create_timer(0.4).timeout
    check(qa.test_health > 40.0, "Full self-target cast delivers after release")
    await create_timer(0.25).timeout
    Input.action_press("qa_skill_2")
    await create_timer(0.3).timeout
    check(qa.active_slot == 2 and qa.transition == "rogue_priest_prepare", "A held next skill buffers through the final cast frames")
    Input.action_release("qa_skill_2")
    await create_timer(0.2).timeout

    qa.set_attack_aim(Vector2.RIGHT)
    Input.action_press("qa_attack")
    await create_timer(0.1).timeout
    check(qa.transition == "attack" and qa.attack_facing == 1, "Held basic attack begins facing right")
    qa.set_attack_aim(Vector2.LEFT)
    await create_timer(0.1).timeout
    check(qa.attack_facing == 1, "A swipe does not turn a committed strike")
    await create_timer(1.0).timeout
    check(qa.transition == "attack" and qa.attack_facing == -1, "The next repeated strike follows the new direction")
    Input.action_release("qa_attack")
    await create_timer(1.0).timeout
    check(qa.transition != "attack", "Releasing attack finishes the strike without repeating")

    qa.set_attack_aim(Vector2.RIGHT)
    Input.action_press("qa_right")
    Input.action_press("qa_attack")
    await create_timer(0.15).timeout
    check(qa.transition == "attack" and qa.current.animation == &"attack_move_forward", "Moving attack begins in the forward variant")
    var target = qa.get_node("TestEnemy")
    var original_target_position: Vector2 = target.global_position
    target.global_position = qa.body.global_position + Vector2(80, 0)
    var hits_before: int = target.hits
    qa.set_attack_aim(Vector2.LEFT)
    await create_timer(0.1).timeout
    check(qa.attack_facing == 1, "Moving strike keeps its original facing until its loop ends")
    await create_timer(0.15).timeout
    check(target.hits == hits_before + 1, "Committed moving strike hits on its original side")
    target.global_position = qa.body.global_position + Vector2(-22, 0)
    await create_timer(0.95).timeout
    check(qa.transition == "attack" and qa.attack_facing == -1 and qa.current.flip_h, "Moving attack follows the next left swipe")
    check(qa.current.animation == &"attack_move_backward", "Reversed facing selects the correct movement variant")
    check(target.hits == hits_before + 2, "Repeated moving strike hits on the new side")
    qa.set_attack_aim(Vector2.RIGHT)
    await create_timer(1.0).timeout
    check(qa.attack_facing == 1 and not qa.current.flip_h, "Moving attack follows the next right swipe")
    Input.action_release("qa_right")
    Input.action_release("qa_attack")
    await create_timer(1.0).timeout
    target.global_position = original_target_position

    Input.action_press("qa_skill_1")
    await create_timer(1.0).timeout
    check(qa.transition == "rogue_priest_channel", "Holding Penance continues into its channel")
    Input.action_release("qa_skill_1")
    await create_timer(0.15).timeout
    check(qa.transition == "rogue_priest_recover" and qa.recovery_cooldown_slot == 1 and qa.skill_cooldowns[1] == 0.0, "Releasing Penance ends the channel and queues its cooldown")

    await create_timer(0.9).timeout
    check(qa.skill_cooldowns[1] > 0.0, "Penance cooldown starts after recovery")
    qa.skill_cooldowns[2] = 0.0
    qa.set_attack_aim(Vector2.RIGHT)
    Input.action_press("qa_attack")
    await create_timer(0.1).timeout
    var anim: AnimatedSprite2D = qa.current
    var duration: float = anim.sprite_frames.get_frame_count(anim.animation) / anim.sprite_frames.get_animation_speed(anim.animation)
    await create_timer(maxf(0.01, duration - 0.22)).timeout
    Input.action_press("qa_skill_2")
    await create_timer(0.4).timeout
    check(qa.active_slot == 2 and qa.transition == "rogue_priest_prepare", "Held next skill buffers through the end of a basic attack")
    Input.action_release("qa_skill_2")
    Input.action_release("qa_attack")
    await create_timer(0.15).timeout
    check(qa.active_slot == -1, "Releasing a buffered skill before preparation cancels it")

    qa.skill_cooldowns[1] = 0.0
    Input.action_press("qa_skill_1")
    await create_timer(1.0).timeout
    check(qa.transition == "rogue_priest_channel", "Penance has entered channel before the grounding test")
    qa.body.position.y -= 150.0
    await create_timer(0.2).timeout
    check(qa.transition != "rogue_priest_channel" and qa.active_slot == -1, "Loss of ground interrupts Penance channel")
    check(qa.skill_cooldowns[1] > 0.0, "An interrupted active channel still consumes its proportional cooldown")
    Input.action_release("qa_skill_1")

    qa.queue_free()
    await process_frame
    if failures == 0:
        print("Priest Phase 2 input checks passed")
    quit(1 if failures else 0)
