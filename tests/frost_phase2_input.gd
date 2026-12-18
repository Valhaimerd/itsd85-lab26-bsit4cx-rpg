extends SceneTree

var failures := 0

func _initialize() -> void:
    run.call_deferred()

func check(value: bool, message: String) -> void:
    if not value:
        failures += 1
        push_error(message)

func run() -> void:
    var qa = load("res://tests/fixtures/class_qa/FrostMageSkillQA.tscn").instantiate()
    root.add_child(qa)
    current_scene = qa
    await create_timer(0.3).timeout
    var enemy = qa.get_node("TestEnemy")
    Input.action_press("qa_skill_weapon")
    await create_timer(0.2).timeout
    check(qa.transition == "rogue_frost_aim", "Icicle begins formation")
    Input.action_release("qa_skill_weapon")
    await create_timer(0.15).timeout
    check(qa.transition == "" and qa.skill_cooldowns[0] == 0.0, "Early Icicle release cancels")

    qa.set_skill_aim(0, Vector2(100, 0), Vector2.ZERO)
    Input.action_press("qa_skill_weapon")
    await create_timer(0.9).timeout
    check(qa.powder_guide.visible and qa.powder_guide.global_position.is_equal_approx(qa._frost_projectile_origin()), "Icicle guide begins on the miniature")
    check(qa.powder_guide.impact_found and not qa.area_preview.visible, "Icicle predicts direct contact without a false area")
    var predicted: Vector2 = qa.powder_guide.impact_position
    var contact_x: float = enemy.global_position.x - 22.0
    var hits_at_launch: int = enemy.hits
    Input.action_release("qa_skill_weapon")
    await create_timer(0.7).timeout
    check(enemy.hits == hits_at_launch + 1 and qa.skill_cooldowns[0] > 0.0, "Released Icicle reaches the predicted enemy")
    check(absf(predicted.x - contact_x) < 2.0, "Icicle guide shows the contact point before knockback")

    Input.action_press("qa_skill_1")
    await create_timer(1.0).timeout
    check(qa.active_slot == 1 and qa.area_preview.visible and is_equal_approx(qa.area_preview.radius, qa.NOVA_RADIUS), "Nova previews its radius while held")
    Input.action_release("qa_skill_1")
    await create_timer(0.15).timeout
    check(qa.winter_ready and qa.recovery_cooldown_slot == 1, "Nova release arms Winter's Chill")
    await create_timer(0.5).timeout
    check(qa.skill_cooldowns[1] > 0.0, "Nova cooldown starts after recovery")

    var before_hits: int = enemy.hits
    qa._frost_projectile_hit(0, "icicle", Vector2(0, 0), qa.get_node("Floor"))
    check(qa.winter_ready, "Icicle terrain impact retains readiness")
    qa._frost_projectile_hit(0, "icicle", enemy.global_position + Vector2(0, -40), enemy)
    check(not qa.winter_ready and enemy.hits == before_hits + 1 and enemy.slow_left > 0.0, "Icicle hit applies slow and consumes readiness")
    var state: Dictionary = qa.frost_states[enemy.get_instance_id()]
    check(state.freeze > 0.0, "Empowered Icicle freezes its target")
    qa._advance_frost_status(2.1)
    check(state.freeze == 0.0, "Freeze expires")

    qa._frost_projectile_hit(2, "lance", enemy.global_position + Vector2(0, -40), enemy, 0.5)
    check(state.freeze == 0.0 and qa.delayed_freezes.size() == 1, "Ice Lance delays its freeze")
    qa._advance_frost_status(0.9)
    check(state.freeze > 0.0, "Ice Lance applies delayed freeze to the hit target")

    qa.winter_cooldown = 0.0
    qa.skill_cooldowns[2] = 0.0
    Input.action_press("qa_skill_2")
    await create_timer(1.7).timeout
    var bar = qa.get_node("SkillHUD").charge_bar
    check(qa.transition == "rogue_frost_aim" and bar.visible and is_equal_approx(bar.fill.size.x, bar.track.size.x),
        "Ice Lance stays fully charged when held past 1.6 seconds")
    Input.action_release("qa_skill_2")
    await create_timer(0.1).timeout
    check(qa.winter_ready and qa.recovery_cooldown_slot == 2, "Released Ice Lance arms Winter's Chill")
    await create_timer(0.5).timeout
    check(qa.skill_cooldowns[2] > 0.0, "Ice Lance cooldown starts after recovery")

    var away: Vector2 = enemy.global_position
    qa._cancel_frost()
    qa._begin_frost(2)
    qa.body.global_position.y -= 150.0
    await create_timer(0.15).timeout
    check(qa.transition != "rogue_frost_aim" and qa.active_slot == -1, "Losing ground cancels an unreleased spell")
    qa.body.global_position.y = 560.0
    await create_timer(0.2).timeout
    enemy.global_position = away

    qa._begin_frost(3)
    check(qa.frost_target_valid, "Blizzard defaults to a ground surface")
    qa.skill_time = qa.FROST_PREP
    qa._release_frost(3)
    check(qa.storms.size() == 1 and qa.winter_ready, "Blizzard release creates an independent storm")
    check(is_equal_approx(qa.storms[0].cloud.scale.x, qa.storms[0].cloud.scale.y) and is_equal_approx(qa.storms[0].cloud.scale.x * 53.0, qa.BLIZZARD_RADIUS * 2.0), "Blizzard cloud matches the area width without distortion")
    var location: Vector2 = qa.storms[0].position
    qa._cancel_frost()
    qa.body.global_position.x += 200.0
    qa._advance_storms(0.1)
    check(qa.storms.size() == 1 and qa.storms[0].position == location, "Placed Blizzard remains world fixed after cast")
    qa._advance_storms(21.0)

    qa.body.global_position = Vector2(410, 560)
    qa.body.velocity = Vector2.ZERO
    await create_timer(0.15).timeout
    var hud = qa.get_node("SkillHUD")
    var start: Vector2 = hud.right_controls.position + hud.buttons.skill3.frame.get_rect().get_center()
    var wheel: float = hud._wheel_radius(start)
    var drag := start + Vector2.LEFT * (wheel * 0.45)
    qa.skill_cooldowns[3] = 0.0
    hud.begin_pointer(9, start)
    await create_timer(0.9).timeout
    hud.move_pointer(9, drag)
    hud.end_pointer(9, drag)
    await create_timer(0.15).timeout
    check(qa.storms.size() == 1 and qa.storms[0].position.x < qa.body.global_position.x - 100.0, "Blizzard uses the final pointer release position")
    qa._advance_storms(21.0)

    await create_timer(0.5).timeout
    qa.set_attack_aim(Vector2.RIGHT)
    Input.action_press("qa_right")
    Input.action_press("qa_attack")
    await create_timer(0.15).timeout
    qa.set_attack_aim(Vector2.LEFT)
    await create_timer(1.1).timeout
    check(qa.transition == "attack" and qa.attack_facing == -1 and qa.current.flip_h, "Moving basic follows the next swipe")
    Input.action_release("qa_right")
    Input.action_release("qa_attack")
    check(qa.storms.is_empty(), "Blizzard expires")

    qa._advance_frost_status(3.0)
    enemy.global_position = Vector2(780, 560)
    qa._start_storm(Vector2(720, 560))
    var storm_hits: int = enemy.hits
    qa._blizzard_shard_hit(enemy)
    qa._advance_frost_status(0.5)
    qa._blizzard_shard_hit(enemy)
    check(enemy.hits == storm_hits + 2, "Both Blizzard shards deal damage")
    check(is_equal_approx(state.chill, 3.0) and state.freeze == 0.0, "Blizzard refreshes Chilling without freezing")
    qa._advance_storms(21.0)
    enemy.global_position = Vector2(1120, 560)
    qa._start_storm(Vector2(1000, 560))
    storm_hits = enemy.hits
    qa._advance_storms(0.1)
    check(enemy.hits == storm_hits, "Solid terrain blocks Blizzard damage")
    qa._advance_storms(21.0)

    qa.queue_free()
    await process_frame
    if failures == 0:
        print("Frost Mage Phase 2 input and status checks passed")
    quit(1 if failures else 0)
