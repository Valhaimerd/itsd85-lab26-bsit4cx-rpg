extends SceneTree

const STAFF_SHAFT_ENDS := {
    &"attack": [Vector2(54, 38.5), Vector2(58, 40.5), Vector2(59, 41)],
    &"attack_move_forward": [Vector2(55, 39.5), Vector2(59, 39.5), Vector2(56, 39.5)],
    &"attack_move_backward": [Vector2(53, 35.5), Vector2(59, 40), Vector2(61, 40)],
}

var failures := 0

func _initialize() -> void:
    run.call_deferred()

func check(ok: bool, message: String) -> void:
    if not ok:
        failures += 1
        push_error(message)

func _staff_effects(qa: Node, action: StringName) -> Array[AnimatedSprite2D]:
    var effects: Array[AnimatedSprite2D] = []
    for child in qa.get_children() + qa.body.get_children():
        if child is AnimatedSprite2D and child.animation == action:
            effects.append(child)
    return effects

func _check_staff_motion(qa: Node, action: StringName, side: int, movement: int) -> void:
    var move_action := &"qa_left" if movement < 0 else &"qa_right"
    var label := "%s facing %s" % [action, "left" if side < 0 else "right"]
    qa.set_attack_aim(Vector2(side, 0))
    if movement != 0:
        Input.action_press(move_action)
    Input.action_press("qa_attack")

    var motion_id := 0
    var one_motion := true
    var no_impact := true
    var saw_peak := false
    var saw_tilted_pose := false
    var matches_tip := true
    var matches_reach := true
    var matches_angle := true
    for _tick in range(36):
        await physics_frame
        no_impact = no_impact and _staff_effects(qa, &"basic_impact").is_empty()
        var effects := _staff_effects(qa, &"basic_motion")
        if effects.is_empty():
            continue
        var effect: AnimatedSprite2D = effects.front()
        if motion_id == 0:
            motion_id = effect.get_instance_id()
        one_motion = one_motion and effects.size() == 1 and effect.get_instance_id() == motion_id

        var body_sprite: AnimatedSprite2D = qa.current
        if body_sprite.animation != action or body_sprite.frame < 2 or body_sprite.frame > 4 or effect.frame > 1:
            continue
        saw_peak = saw_peak or effect.frame == 1
        # From the live 64 px native sheets: plain shaft ends on body frames 2–4,
        # and the longest silver streak runs from x24 to x37 at y34.5.
        var shaft_end: Vector2 = STAFF_SHAFT_ENDS[action][body_sprite.frame - 2]
        var shaft_tip := body_sprite.to_global(body_sprite.offset + Vector2(side * (shaft_end.x - 32), shaft_end.y - 32))
        var streak_start := effect.to_global(effect.offset + Vector2(side * (24 - 32), 34.5 - 32))
        var streak_end := effect.to_global(effect.offset + Vector2(side * (37 - 32), 34.5 - 32))
        matches_tip = matches_tip and streak_start.distance_to(shaft_tip) <= 1.25
        matches_reach = matches_reach and absf(streak_end.x - qa.body.global_position.x - side * 80) <= 1.25
        if action == &"attack_move_backward" and body_sprite.frame == 2:
            saw_tilted_pose = true
            var rise := streak_end.y - streak_start.y
            var run := absf(streak_end.x - streak_start.x)
            matches_angle = matches_angle and absf(rise + 0.262 * run) <= 1.25
        elif action == &"attack" and body_sprite.frame == 3:
            matches_angle = matches_angle and absf(streak_end.y - streak_start.y) <= 1.25

    Input.action_release("qa_attack")
    if movement != 0:
        Input.action_release(move_action)
    check(motion_id != 0 and one_motion and saw_peak, "%s plays one visible staff streak" % label)
    check(action != &"attack_move_backward" or saw_tilted_pose, "%s samples the tilted release pose" % label)
    check(no_impact, "%s plays no contact burst on a miss" % label)
    check(matches_tip and matches_reach and matches_angle, "%s tracks the shaft through the outer edge of the attack box" % label)
    await create_timer(0.3).timeout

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
    check(_staff_effects(qa, &"basic_impact").size() == 1, "A confirmed staff hit creates one contact burst")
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

    var enemies := get_nodes_in_group("rogue_test_enemies")
    var enemy_positions: Array[Vector2] = []
    for enemy in enemies:
        enemy_positions.append(enemy.global_position)
        enemy.global_position.y -= 1000
    for side in [-1, 1]:
        await _check_staff_motion(qa, &"attack", side, 0)
        await _check_staff_motion(qa, &"attack_move_forward", side, side)
        await _check_staff_motion(qa, &"attack_move_backward", side, -side)
    for index in range(enemies.size()):
        enemies[index].global_position = enemy_positions[index]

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
