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
    var body = qa.body
    var ally = qa.living_allies[0]
    var enemy = qa.get_node("TestEnemy")
    check(qa.selected == 4 and body.is_on_floor(), "Priest starts grounded in the isolated QA arena")
    check(qa.skill_assets.size() == 22 and qa.skill_icons.size() == 5, "Approved Priest assets and icons are loaded")
    for effect_name in ["penance_impact", "radiant_damage_burst", "radiant_healing_burst", "circle_healing_pulse"]:
        var effect: AnimatedSprite2D = qa._make_effect(effect_name)
        check(is_equal_approx(effect.speed_scale, 1.4), "%s plays 1.4 times faster" % effect_name)
        effect.free()

    qa._begin_cast(0)
    qa._update_camera_and_pointer(0.01)
    check(qa.range_preview.visible and is_equal_approx(qa.range_preview.radius, qa.CAST_RANGE), "Radiant Burst displays its actual range")
    check(qa.highlighted_target == body and not qa.area_preview.visible, "Radiant Burst highlights self without a false impact area")
    qa._release_cast(0)
    check(qa.active_slot == -1 and qa.skill_cooldowns[0] == 0.0, "Early Radiant Burst release cancels without cooldown")

    qa.test_health = 50.0
    qa._begin_cast(0)
    qa._step_skill(0.81)
    qa._release_cast(0)
    qa._step_skill(0.26)
    check(qa.test_health > 50.0 and qa.test_health < 100.0, "Ready self-target Radiant Burst heals once")
    check(qa._state(body).focus == 1, "Actual healing triggers Healing Focus")
    qa._cancel_cast()

    qa.skill_cooldowns[0] = 0.0
    qa._begin_cast(0)
    qa.target_selector_moved[0] = true
    qa.skill_aim[0] = Vector2(100, 0)
    qa.skill_world[0] = enemy.global_position + Vector2(0, -40)
    qa._update_camera_and_pointer(0.01)
    check(qa.highlighted_target == enemy, "Dragged Radiant Burst highlights the eligible target")
    qa._step_skill(0.81)
    qa._release_cast(0)
    var old_enemy_position: Vector2 = enemy.global_position
    enemy.global_position += Vector2(1000, 0)
    var hits_before_invalid: int = enemy.hits
    qa._step_skill(0.26)
    check(enemy.hits == hits_before_invalid and qa.skill_cooldowns[0] == 0.0, "An out-of-range locked recipient is not hit or retargeted")
    enemy.global_position = old_enemy_position
    qa._cancel_cast()
    qa._begin_cast(0)
    qa.target_selector_moved[0] = true
    qa.skill_aim[0] = Vector2(100, 0)
    qa.skill_world[0] = enemy.global_position + Vector2(0, -40)
    qa._step_skill(0.81)
    qa._release_cast(0)
    qa._step_skill(0.26)
    var radiant_burst: AnimatedSprite2D
    for node in qa.get_children():
        if node is AnimatedSprite2D and node.animation == &"radiant_damage_burst":
            radiant_burst = node
    check(is_instance_valid(radiant_burst) and radiant_burst.scale.is_equal_approx(Vector2.ONE * 3.0), "Radiant Burst enemy impact is uniformly 1.5 times its previous size")
    check(enemy.hits == hits_before_invalid + 1, "Radiant Burst damage remains a single hit")
    qa._cancel_cast()
    qa.focus_gate = 0.0
    var focus_before: int = qa._state(body).focus
    qa.test_health = 100.0
    qa.heal_recipient(body, 20.0)
    check(qa._state(body).focus == focus_before, "Full overheal does not trigger Healing Focus")
    qa.grant_absorption(body, 4.0)
    check(qa._state(body).focus == focus_before, "Absorption alone does not trigger Healing Focus")
    check(qa._state(body).fx.scale.is_equal_approx(Vector2.ONE * 3.6), "Absorption glint is 1.8 times its previous scale")
    check(is_equal_approx(qa._state(body).shield, 4.4), "Healing Focus increases the base four-point grant")
    check(is_equal_approx(qa._state(body).shield_left, 3.0), "A new Penance shield lasts three seconds")
    for stack in range(2, 5):
        qa._step_recipient_states(0.4)
        qa.grant_absorption(body, 4.0)
        check(qa._state(body).stacks == stack, "Penance adds a stack on each eligible impact up to four")
        check(is_equal_approx(qa._state(body).shield_left, 3.0), "Stacking refreshes the three-second shield timer")
    check(is_equal_approx(qa._state(body).shield, 12.0), "Penance caps at 12 even with Healing Focus")
    qa.damage_recipient(body, 5.0)
    var spent: float = qa._state(body).shield
    qa._step_recipient_states(0.5)
    qa.grant_absorption(body, 4.0)
    check(is_equal_approx(qa._state(body).shield, spent), "Refreshing shield at cap keeps the spent shield spent")
    check(is_equal_approx(qa._state(body).shield_left, 3.0), "An impact at cap refreshes the shield timer")

    var ally_start: float = ally.health
    var self_shield: float = qa._state(body).shield
    var enemy_hits: int = enemy.hits
    var enemy_health: float = enemy.health
    qa.penance_impact(enemy.global_position + Vector2(0, -40), enemy)
    check(is_equal_approx(qa.BOLT_RADIUS * qa.BOLT_RADIUS, 10000.0 * 0.75), "Penance area is 75 percent of its previous area")
    var impact: AnimatedSprite2D
    for node in qa.get_children():
        if node is AnimatedSprite2D and node.animation == &"penance_impact":
            impact = node
    check(is_instance_valid(impact) and is_equal_approx(impact.scale.x * 23.0, qa.BOLT_RADIUS * 1.5), "Penance impact spans 75 percent of the blast diameter")
    check(enemy.hits == enemy_hits + 1 and is_equal_approx(enemy_health - enemy.health, 5.0),
        "A Penance impact deals five area damage exactly once")
    var blast_center: Vector2 = enemy.global_position + Vector2(0, -40)
    qa.penance_impact(blast_center + Vector2(qa.BOLT_RADIUS - 1.0, 0), null)
    check(enemy.hits == enemy_hits + 2, "Penance hits just inside the reduced radius")
    qa.penance_impact(blast_center + Vector2(qa.BOLT_RADIUS + 1.0, 0), null)
    check(enemy.hits == enemy_hits + 2, "Penance does not hit outside the reduced radius")
    check(qa._state(body).shield == self_shield, "Capped remote shield refresh does not refill")
    qa.penance_impact(ally.global_position + Vector2(0, -40), ally)
    check(is_equal_approx(qa._state(ally).shield, 4.0) and ally.health == ally_start,
        "Penance grants four shield to an ally without changing HP")
    qa._step_recipient_states(2.99)
    check(qa._state(ally).shield > 0.0, "Shield persists until three seconds")
    qa._step_recipient_states(0.02)
    check(qa._state(ally).shield == 0.0 and qa._state(ally).stacks == 0, "Shield and stacks expire after three seconds")
    for grant in range(1, 4):
        qa.grant_absorption(ally, 4.0)
        check(is_equal_approx(qa._state(ally).shield, 4.0 * grant), "Penance must stack 4, 8, then 12")
    qa.damage_recipient(ally, 3.0)
    qa.grant_absorption(ally, 4.0)
    check(qa._state(ally).stacks == 4 and is_equal_approx(qa._state(ally).shield, 12.0), "A fourth grant can refill a spent shield up to 12")
    qa.damage_recipient(ally, 3.0)
    qa._step_recipient_states(1.0)
    qa.grant_absorption(ally, 4.0)
    check(is_equal_approx(qa._state(ally).shield, 9.0) and is_equal_approx(qa._state(ally).shield_left, 3.0), "An impact after four grants only refreshes the timer")
    qa._step_recipient_states(3.0)

    qa._begin_cast(1)
    qa.skill_aim[1] = Vector2(100, 18)
    qa._update_camera_and_pointer(0.01)
    check(qa.powder_guide.visible and qa.powder_guide.global_position.is_equal_approx(body.global_position + qa._staff_tip_offset()), "Penance guide starts at staff tip")
    check(qa.powder_guide.impact_found and qa.area_preview.visible and is_equal_approx(qa.area_preview.radius, qa.BOLT_RADIUS), "Penance guide shows real contact blast radius")
    qa.skill_aim[1] = Vector2(0, -100)
    qa._update_camera_and_pointer(0.01)
    check(not qa.powder_guide.impact_found and not qa.area_preview.visible, "Penance lifetime miss shows no impact area")
    qa.skill_aim[1] = (ally.global_position + Vector2(0, -40) - body.global_position - qa._staff_tip_offset()).normalized() * 100.0
    qa._update_camera_and_pointer(0.01)
    var predicted_contact: Vector2 = qa.powder_guide.impact_position
    var captured := {"contact": Vector2.INF, "collider": null}
    var bolt = qa._launch_bolt()
    bolt.impacted.connect(func(at, collider): captured.contact = at; captured.collider = collider)
    qa._cancel_cast()
    await create_timer(0.6).timeout
    check(captured.collider == ally, "A Penance projectile actually contacts the intended ally")
    check(captured.contact.distance_to(predicted_contact) < 1.0, "The Penance guide matches real projectile contact")

    var state_before_block: float = qa._state(body).shield
    qa.penance_impact(body.global_position + Vector2(800, -200), qa.get_node("Floor"))
    check(qa._state(body).shield == state_before_block, "A remote terrain-only impact does not grant Priest absorption")

    qa._begin_cast(2)
    qa._update_camera_and_pointer(0.01)
    check(qa.area_preview.visible and is_equal_approx(qa.area_preview.radius, qa.CIRCLE_RADIUS), "Healing circle previews its true radius")
    var old_ally_position: Vector2 = ally.global_position
    ally.global_position = body.global_position + Vector2(100, 0)
    qa.test_health = 40.0
    ally.health = 40.0
    qa._step_skill(0.81)
    qa._release_cast(2)
    qa._step_skill(0.26)
    var pulse: AnimatedSprite2D
    for node in qa.get_children():
        if node is AnimatedSprite2D and node.animation == &"circle_healing_pulse":
            pulse = node
    check(is_instance_valid(pulse) and is_equal_approx(pulse.scale.x * 47.0, qa.CIRCLE_RADIUS * 2.0) and is_equal_approx(pulse.scale.x, pulse.scale.y), "Healing pulse matches area width without changing its aspect ratio")
    check(qa.test_health > 40.0 and ally.health > 40.0, "Circle of Healing heals self and a nearby ally")
    var circle_healed: float = ally.health
    qa._step_skill(0.2)
    check(ally.health == circle_healed, "Circle of Healing does not repeat its healing pulse")
    ally.global_position = old_ally_position
    qa._cancel_cast()
    qa._start_barrier()
    check(qa.barrier_left > 0.0 and qa.barrier_visuals.size() == 2, "Barrier uses both approved semicircles")
    await physics_frame
    var center: Vector2 = qa.barrier_center
    var enemy_query := PhysicsRayQueryParameters2D.create(center + Vector2(-qa.BARRIER_RADIUS - 40, 0), center, 8)
    var friendly_query := PhysicsRayQueryParameters2D.create(center + Vector2(-qa.BARRIER_RADIUS - 40, 0), center, 1 | 4 | 16)
    check(not qa.get_world_2d().direct_space_state.intersect_ray(enemy_query).is_empty(), "Hostile projectile mask hits the Barrier boundary")
    check(qa.get_world_2d().direct_space_state.intersect_ray(friendly_query).is_empty(), "Friendly projectile mask passes through the Barrier")
    qa.test_health = 60.0
    qa.damage_recipient(body, 40.0)
    check(qa.test_health == 60.0, "Barrier prevents damage inside")
    var upper_barrier: AnimatedSprite2D = qa.barrier_visuals[0]
    var lower_barrier: AnimatedSprite2D = qa.barrier_visuals[1]
    var upper_before := upper_barrier.global_position
    var lower_before := lower_barrier.global_position
    qa._end_barrier()
    check(upper_barrier.animation == &"barrier_disappearance" and lower_barrier.animation == &"barrier_disappearance", "Both Barrier halves play disappearance")
    check(upper_barrier.offset.is_equal_approx(Vector2(0.5, -1.0)) and lower_barrier.offset == upper_barrier.offset, "Both Barrier halves align the disappearance to the appearance outline")
    check(upper_barrier.global_position == upper_before and lower_barrier.global_position == lower_before and lower_barrier.scale.y < 0.0, "Disappearance stays anchored and mirrored around the Barrier")
    qa._state(body).shield = 0.0
    qa.damage_recipient(body, 10.0)
    check(qa.test_health == 50.0, "Damage resumes after Barrier ends")
    var reset := InputEventKey.new()
    reset.physical_keycode = KEY_R
    reset.pressed = true
    qa._input(reset)
    check(qa.test_health == 100.0 and ally.health == 50.0 and qa.recipient_state.is_empty(), "R resets health, ally fixtures and status pools")

    qa.queue_free()
    await process_frame
    if failures == 0:
        print("Priest Phase 2 QA checks passed")
    quit(1 if failures else 0)
