extends SceneTree
func _initialize() -> void: run.call_deferred()
func run() -> void:
    var a = load("res://scenes/qa/monsters/boss/set1/set1boss.tscn").instantiate()
    root.add_child(a)
    a.leshen.global_position = Vector2(1200, 512)
    a.player.body.global_position = Vector2(300, 512)
    a.leshen.facing = 1
    for i in range(5): await physics_frame
    a._set_ai(true)
    var ai = a.boss_ai
    var boss = a.leshen
    ai.set_physics_process(false)
    for i in range(1800):
        if a.navigation_map.prepare_profile(ai.navigator.profile):
            break
        await physics_frame
    if not a.navigation_map.prepare_profile(ai.navigator.profile):
        push_error("Leshen navigation profile did not become ready"); quit(1); return
    var hit_position: Vector2 = a.player.body.global_position
    a.player._combat_hit(boss, 5.0)
    if not ai.encountered or ai.last_seen != hit_position or ai.memory != 10.0 or not ai.encounter_scream_pending:
        push_error("Unseen direct hit failed to alert Leshen and start an encounter"); quit(1); return
    a.player.body.global_position = Vector2(200, 512)
    boss.receive_ongoing_test_damage(1.0)
    if ai.last_seen != hit_position or ai.memory != 10.0:
        push_error("Ongoing damage exposed the player's new position"); quit(1); return
    ai._physics_process(0.016)
    if boss.action != "ground_scream" or not ai.encounter_scream_active:
        push_error("Hidden hit did not start the encounter opener"); quit(1); return
    boss.action = ""
    ai.previous_action = "ground_scream"
    ai._physics_process(0.016)
    if boss.ai_axis >= 0.0 or ai.last_seen != hit_position:
        push_error("Leshen did not pursue the recorded hit position after the opener"); quit(1); return
    ai._warn("claw")
    var prior_warning: float = ai.warning
    boss.receive_damage_from(a.player, 1.0)
    if ai.warning != prior_warning or ai.pending != "claw" or ai.last_seen != a.player.body.global_position:
        push_error("Damage alert interrupted the committed attack warning"); quit(1); return
    ai._clear_warning()
    ai.pending = ""
    ai.charge_remaining = 2.0
    boss.receive_damage_from(a.player, 1.0)
    if ai.charge_remaining != 2.0:
        push_error("Damage alert interrupted charge"); quit(1); return
    boss.action = "scream_loop"
    boss.receive_damage_from(a.player, 1.0)
    if boss.action != "scream_loop":
        push_error("Damage alert interrupted airborne scream"); quit(1); return
    boss.action = ""
    ai.charge_remaining = 0.0
    ai.previous_action = ""
    boss.health = boss.max_health * 0.5 + 1.0
    boss.receive_damage_from(a.player, 1.0)
    ai._physics_process(0.016)
    if ai.phase != 2 or ai.scream_timer > 60.0 or ai.scream_timer < 59.9:
        push_error("Damage alert did not preserve the phase-two scream timer"); quit(1); return
    a._set_ai(false)
    ai.memory = 0.0
    boss.receive_damage_from(a.player, 1.0)
    if ai.memory != 0.0:
        push_error("Damage alert activated disabled AI"); quit(1); return
    var guest := preload("res://tests/fixtures/class_qa/ArcherSkillQA.tscn").instantiate()
    a.add_child(guest)
    guest.stop_preview()
    guest.add_to_group("wolf_target_actors")
    boss.facing = 1
    guest.body.global_position = boss.global_position + Vector2(180, 0)
    ai.set_enabled(true)
    if not ai._sees_actor(guest) or ai._sees_actor(a.player):
        push_error("Boss alternative-target fixture lacks the expected sight lines"); quit(1); return
    ai._physics_process(0.016)
    if ai.target != guest or boss.target != guest:
        push_error("Leshen did not perceive a guest while his prior target was outside perception"); quit(1); return
    ai._warn("throw")
    ai.forget_actor(guest)
    guest.remove_from_group("wolf_target_actors")
    guest.free()
    boss.receive_damage_from(a.player, 1.0)
    if is_instance_valid(ai.target) or ai.pending != "throw":
        push_error("Departure or a new hit changed the recipient of a committed thorn throw"); quit(1); return
    print("Direct damage alerts, burn privacy and committed states passed")
    a.queue_free()
    await process_frame
    quit(0)
