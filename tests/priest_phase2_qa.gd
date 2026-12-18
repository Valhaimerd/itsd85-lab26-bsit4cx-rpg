extends SceneTree

var failures := 0

func _initialize() -> void:
    run.call_deferred()

func check(ok: bool, message: String) -> void:
    if not ok:
        failures += 1
        push_error(message)

func check_barrier_seam(upper: AnimatedSprite2D, lower: AnimatedSprite2D, center: Vector2, animation: StringName, horizontal_registration: float) -> void:
    check(upper.animation == animation and lower.animation == animation, "Both Barrier halves play %s" % animation)
    check(upper.sprite_frames == lower.sprite_frames, "Barrier halves share frames during %s" % animation)
    check(upper.global_position.is_equal_approx(center) and lower.global_position.is_equal_approx(center),
        "Both Barrier halves stay anchored to the cast center during %s" % animation)
    if not upper.sprite_frames.has_animation(animation) or not lower.sprite_frames.has_animation(animation):
        return
    var upper_texture := upper.sprite_frames.get_frame_texture(animation, 0)
    var lower_texture := lower.sprite_frames.get_frame_texture(animation, 0)
    var upper_join := upper.offset + Vector2(0, upper_texture.get_height())
    var lower_join := lower.offset + Vector2(0, lower_texture.get_height())
    if upper.centered:
        upper_join -= upper_texture.get_size() * 0.5
    if lower.centered:
        lower_join -= lower_texture.get_size() * 0.5
    var left := upper.to_global(upper_join)
    var right := upper.to_global(upper_join + Vector2(upper_texture.get_width(), 0))
    check(left.is_equal_approx(lower.to_global(lower_join))
        and right.is_equal_approx(lower.to_global(lower_join + Vector2(lower_texture.get_width(), 0)))
        and is_equal_approx(left.y, center.y) and is_equal_approx(right.y, center.y)
        and is_equal_approx((left.x + right.x) * 0.5, center.x + horizontal_registration * upper.scale.x)
        and upper.to_global(upper_join + Vector2.UP).y < center.y
        and lower.to_global(lower_join + Vector2.UP).y > center.y,
        "Barrier edges meet across the horizontal center without overlap during %s" % animation)
    var atlas_frame := upper_texture as AtlasTexture
    var image: Image = atlas_frame.atlas.get_image() if atlas_frame != null and animation == &"barrier_hold" else null
    for frame in range(upper.sprite_frames.get_frame_count(animation)):
        var texture := upper.sprite_frames.get_frame_texture(animation, frame) as AtlasTexture
        check(texture != null and texture.region.size == Vector2(128, 88),
            "Barrier %s frame %d removes the transparent seam rows" % [animation, frame])
        if texture != null and image != null:
            var region := Rect2i(texture.region)
            var middle_pixel := Vector2i(region.get_center().x, region.end.y - 1)
            check(image.get_pixelv(middle_pixel).a > 0.1, "Barrier hold frame %d carries visible fill to the seam" % frame)

func check_priest_formation(actor: AnimatedSprite2D, effect: AnimatedSprite2D, action: StringName, side: float, frame: int) -> void:
    var label := "%s facing %s" % [action, "left" if side < 0 else "right"]
    var expected_flip := side < 0
    var correct_clip := is_instance_valid(effect) and effect.animation == action
    check(correct_clip and actor.flip_h == expected_flip and effect.flip_h == expected_flip, "%s mirrors with the Priest" % label)
    if not correct_clip:
        return
    effect.frame = frame
    var texture := effect.sprite_frames.get_frame_texture(action, effect.frame) as AtlasTexture
    check(texture != null, "%s uses the native skill atlas" % label)
    if texture == null:
        return
    var atlas_image := texture.atlas.get_image()
    var region := Rect2i(texture.region)
    var solid_bounds := Rect2i()
    # The miniature atlases retain nearly transparent pixels beyond the visible core.
    for y in range(region.size.y):
        for x in range(region.size.x):
            var pixel := Vector2i(x, y)
            if atlas_image.get_pixelv(region.position + pixel).a >= 0.25:
                var pixel_bounds := Rect2i(pixel, Vector2i.ONE)
                solid_bounds = solid_bounds.merge(pixel_bounds) if solid_bounds.has_area() else pixel_bounds
    check(solid_bounds.has_area(), "%s has a visible core above the staff" % label)
    if not solid_bounds.has_area():
        return
    var bottom_center := Vector2(solid_bounds.position.x + solid_bounds.size.x * 0.5, solid_bounds.end.y)
    if effect.flip_h:
        bottom_center.x = region.size.x - bottom_center.x
    if effect.centered:
        bottom_center -= Vector2(region.size) * 0.5
    var cross_top := Vector2(15 if actor.flip_h else 49, 15)
    if actor.centered:
        cross_top -= Vector2(32, 32)
    var gap := actor.to_global(actor.offset + cross_top) - effect.to_global(effect.offset + bottom_center)
    check(absf(gap.x) <= 1.05 and gap.y >= 3.95 and gap.y <= 8.05,
        "%s visibly centers above the staff cross with a small gap (actual %s)" % [label, gap])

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

    var original_facing: int = qa.facing
    var formation_prefixes := [&"radiant", &"penance", &"circle", &"barrier"]
    var formed_frames := [4, 5, 2, 4]
    for side in [1.0, -1.0]:
        qa._face_aim_direction(Vector2.RIGHT * side)
        for slot in range(formation_prefixes.size()):
            var prefix: StringName = formation_prefixes[slot]
            qa._begin_cast(slot)
            check_priest_formation(qa.current, qa.cast_fx, prefix + &"_mini_formation", side, formed_frames[slot])
            qa._step_skill(0.81)
            check_priest_formation(qa.current, qa.cast_fx, prefix + &"_mini_hold", side, 0)
            qa._cancel_cast()
    qa._face_aim_direction(Vector2.RIGHT * original_facing)

    qa._begin_cast(0)
    qa._update_camera_and_pointer(0.01)
    check(qa.range_preview.visible and is_equal_approx(qa.range_preview.radius, qa.CAST_RANGE), "Radiant Burst displays its actual range")
    check(qa.highlighted_target == body and not qa.area_preview.visible, "Radiant Burst highlights self without a false impact area")
    qa._release_cast(0)
    check(qa.active_slot == -1 and qa.skill_cooldowns[0] == 0.0, "Early Radiant Burst release cancels without cooldown")
    check(qa.healing_focus_stacks == 0, "Preparation and early release grant no Focus")

    qa.test_health = 50.0
    qa._begin_cast(0)
    qa._step_skill(0.81)
    qa._release_cast(0)
    qa._step_skill(0.26)
    check(is_equal_approx(qa.test_health, 60.5), "Radiant Burst uses its new Focus stack for the self-heal")
    check(qa.healing_focus_stacks == 1, "A delivered weapon cast grants one Focus stack")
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
    check(qa.healing_focus_stacks == 1, "An invalid cast grants no Focus")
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
    check(qa.healing_focus_stacks == 2, "A damaging weapon cast also grants a stack")
    qa._step_healing_focus(0.5)
    var focus_time: float = qa.healing_focus_left
    qa.test_health = 50.0
    var healed: float = qa.heal_recipient(body, 20.0)
    check(is_equal_approx(healed, 22.0) and qa.healing_focus_stacks == 2 and qa.healing_focus_left == focus_time,
        "A raw heal uses Focus without granting or refreshing it")
    qa.grant_absorption(body, 4.0)
    check(qa.healing_focus_stacks == 2 and qa.healing_focus_left == focus_time, "A shield grant does not add or refresh Focus")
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
    check(is_equal_approx(spent, 7.0), "Penance absorbs the full hit at zero Armor")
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
    check(is_equal_approx(qa._state(ally).shield, 4.4) and ally.health == ally_start,
        "Penance uses the Priest's Focus for an ally without changing HP")
    qa._step_healing_focus(8.0)
    check(qa.healing_focus_stacks == 0 and is_equal_approx(qa._state(ally).shield, 4.4),
        "Focus expires without changing existing shield pools")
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
    var formation: AnimatedSprite2D = qa.cast_fx
    var core := formation.to_global(formation.offset + Vector2(0.0, -0.5))
    check(qa.powder_guide.visible and qa.powder_guide.global_position.is_equal_approx(core), "Penance guide starts on its visible formation")
    check(qa.powder_guide.impact_found and qa.area_preview.visible and is_equal_approx(qa.area_preview.radius, qa.BOLT_RADIUS), "Penance guide shows real contact blast radius")
    qa.skill_aim[1] = Vector2(0, -100)
    qa._update_camera_and_pointer(0.01)
    check(not qa.powder_guide.impact_found and not qa.area_preview.visible, "Penance lifetime miss shows no impact area")
    qa.skill_aim[1] = (ally.global_position + Vector2(0, -40) - core).normalized() * 100.0
    qa._update_camera_and_pointer(0.01)
    var predicted_contact: Vector2 = qa.powder_guide.impact_position
    var captured := {"contact": Vector2.INF, "collider": null}
    var bolt = qa._launch_bolt()
    check(bolt.global_position.is_equal_approx(core), "Penance bolt launches from the visible spell")
    bolt.impacted.connect(func(at, collider): captured.contact = at; captured.collider = collider)
    qa._cancel_cast()
    await create_timer(0.6).timeout
    check(captured.collider == ally, "A Penance projectile actually contacts the intended ally")
    check(captured.contact.distance_to(predicted_contact) < 1.0, "The Penance guide matches real projectile contact")

    for facing in [1, -1]:
        qa._begin_cast(1)
        qa._face_aim_direction(Vector2(facing, 0))
        qa.skill_aim[1] = Vector2(facing * 100, 0)
        qa.transition = "rogue_priest_channel"
        qa._start_mini("penance_mini_hold")
        var held: AnimatedSprite2D = qa.cast_fx
        var held_core := held.to_global(held.offset + Vector2(-0.5 * facing, -0.5))
        qa._update_camera_and_pointer(0.0)
        var held_bolt: Node2D = qa._launch_bolt()
        check(qa.powder_guide.global_position.is_equal_approx(held_core) and held_bolt.global_position.is_equal_approx(held_core),
            "Penance guide and bolt share the held core facing %d" % facing)
        held_bolt.queue_free()
        qa._cancel_cast()
    qa._face_aim_direction(Vector2.RIGHT)

    var state_before_block: float = qa._state(body).shield
    qa.penance_impact(body.global_position + Vector2(800, -200), qa.get_node("Floor"))
    check(qa._state(body).shield == state_before_block, "A remote terrain-only impact does not grant Priest absorption")

    qa._begin_cast(1)
    qa.skill_aim[1] = Vector2.UP * 100.0
    qa._step_skill(0.81)
    check(qa.healing_focus_stacks == 0, "Penance preparation grants no Focus")
    qa._step_skill(0.02)
    check(qa.healing_focus_stacks == 1, "Launching the first Penance bolt grants one Focus stack")
    qa._step_healing_focus(0.4)
    qa._step_skill(0.4)
    check(qa.healing_focus_stacks == 1 and is_equal_approx(qa.healing_focus_left, 7.6),
        "Further bolts in the same channel leave Focus unchanged")
    qa._release_cast(1)
    qa._cancel_cast()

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
    check(is_equal_approx(qa.test_health, 56.5) and is_equal_approx(ally.health, 56.5) and qa.healing_focus_stacks == 2,
        "Circle uses the same caster Focus for both recipients and grants one stack")
    var circle_healed: float = ally.health
    qa._step_skill(0.2)
    check(ally.health == circle_healed, "Circle of Healing does not repeat its healing pulse")
    ally.global_position = old_ally_position
    qa._cancel_cast()
    qa._begin_cast(3)
    qa._step_skill(0.81)
    qa._release_cast(3)
    qa._step_skill(0.26)
    qa._cancel_cast()
    check(qa.healing_focus_stacks == 3, "Barrier grants Focus without healing")
    var has_both_halves: bool = qa.barrier_left > 0.0 and qa.barrier_visuals.size() == 2
    check(has_both_halves, "Barrier uses both approved semicircles")
    if not has_both_halves:
        quit(1)
        return
    var center: Vector2 = qa.barrier_center
    var upper_barrier: AnimatedSprite2D = qa.barrier_visuals[0]
    var lower_barrier: AnimatedSprite2D = qa.barrier_visuals[1]
    check_barrier_seam(upper_barrier, lower_barrier, center, &"barrier_appearance", 0.0)
    for half: AnimatedSprite2D in [upper_barrier, lower_barrier]:
        var texture := half.sprite_frames.get_frame_texture(half.animation, half.frame) as AtlasTexture
        check(half.texture_filter == CanvasItem.TEXTURE_FILTER_LINEAR and texture.filter_clip,
            "Each Barrier half uses linear filtering clipped to the current frame")
    var hold_transition := {"paired": false}
    var record_hold_transition := func():
        hold_transition.paired = upper_barrier.animation == &"barrier_hold" and lower_barrier.animation == &"barrier_hold"
    upper_barrier.animation_finished.connect(record_hold_transition, CONNECT_ONE_SHOT)
    await physics_frame
    var enemy_query := PhysicsRayQueryParameters2D.create(center + Vector2(-qa.BARRIER_RADIUS - 40, 0), center, 8)
    var friendly_query := PhysicsRayQueryParameters2D.create(center + Vector2(-qa.BARRIER_RADIUS - 40, 0), center, 1 | 4 | 16)
    check(not qa.get_world_2d().direct_space_state.intersect_ray(enemy_query).is_empty(), "Hostile projectile mask hits the Barrier boundary")
    check(qa.get_world_2d().direct_space_state.intersect_ray(friendly_query).is_empty(), "Friendly projectile mask passes through the Barrier")
    qa.test_health = 60.0
    qa.damage_recipient(body, 40.0)
    check(qa.test_health == 60.0, "Barrier prevents damage inside")
    await create_timer(1.0).timeout
    check(hold_transition.paired, "Both Barrier halves enter hold together when appearance finishes")
    check_barrier_seam(upper_barrier, lower_barrier, center, &"barrier_hold", 0.0)
    upper_barrier.frame = 3
    check(lower_barrier.frame == upper_barrier.frame, "The mirrored Barrier samples the upper half's frame")
    qa._end_barrier()
    check_barrier_seam(upper_barrier, lower_barrier, center, &"barrier_disappearance", 0.5)
    qa._state(body).shield = 0.0
    qa.damage_recipient(body, 10.0)
    check(qa.test_health == 50.0, "A Priest with zero Armor takes the full hit outside Barrier")
    qa.test_health = qa.max_health
    qa.active_slot = 0
    qa.locked_recipient = body
    for i in range(3):
        qa._step_healing_focus(0.5)
        qa._deliver_cast()
    check(qa.healing_focus_stacks == 5 and qa.healing_focus_left == 8.0,
        "Full-health casts build to five stacks and a cast at cap refreshes Focus")
    qa.test_health = 50.0
    check(is_equal_approx(qa.heal_recipient(body, 10.0), 12.5), "Five stacks grant 25% outgoing healing")
    qa._step_recipient_states(3.1)
    qa.grant_absorption(ally, 4.0)
    check(is_equal_approx(qa._state(ally).shield, 5.0), "Five stacks grant 25% outgoing shield absorption")
    var reset := InputEventKey.new()
    reset.physical_keycode = KEY_R
    reset.pressed = true
    qa._input(reset)
    check(qa.test_health == 100.0 and ally.health == 50.0 and qa.recipient_state.is_empty(), "R resets health, ally fixtures and status pools")
    check(qa.healing_focus_stacks == 0 and qa.healing_focus_left == 0.0, "R clears the Priest's Focus")
    await create_timer(1.0).timeout
    check(not is_instance_valid(upper_barrier) and not is_instance_valid(lower_barrier), "Both Barrier halves are freed after disappearance")

    qa.queue_free()
    await process_frame
    if failures == 0:
        print("Priest Phase 2 QA checks passed")
    quit(1 if failures else 0)
