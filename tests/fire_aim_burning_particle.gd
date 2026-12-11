extends SceneTree

var failures := 0

func _initialize() -> void:
    run.call_deferred()

func check(ok: bool, message: String) -> void:
    if not ok:
        failures += 1
        push_error(message)

func run() -> void:
    var qa = load("res://tests/fixtures/class_qa/FireMageSkillQA.tscn").instantiate()
    root.add_child(qa)
    current_scene = qa
    await create_timer(0.4).timeout
    var enemy = qa.get_node("TestEnemy")
    qa._begin_fire(0)
    qa.skill_aim[0] = Vector2(-100, 0)
    qa._step_skill(0.01)
    check(qa.facing == -1 and qa.current.flip_h, "Holding left turns the caster")
    check(qa.fire_fx.flip_h, "The formation mirrors with the caster")
    qa.skill_aim[0] = Vector2(100, 0)
    qa._step_skill(0.01)
    check(qa.facing == 1 and not qa.current.flip_h, "Changing aim turns back without releasing")
    check(not qa.fire_fx.flip_h, "The formation follows changes in facing")
    qa.skill_aim[0] = Vector2(100, -100)
    qa._step_skill(0.01)
    qa._update_camera_and_pointer(0.01)
    for point in qa.powder_guide.points:
        check(absf(point.x + point.y) < 0.1, "Diagonal prediction remains a straight line")
    qa.skill_aim[0] = Vector2(100, 0)
    qa._step_skill(0.01)
    qa._update_camera_and_pointer(0.01)
    check(qa.powder_guide.visible and not qa.aim_pointer.visible, "Fireball uses the straight trajectory guide")
    check(qa.powder_guide.impact_found, "Guide detects a projectile collision")
    check(qa.powder_guide.global_position.distance_to(qa._staff_tip_global()) < 0.1, "Guide begins at the staff tip")
    check(qa.area_preview.visible and is_equal_approx(qa.area_preview.radius, qa.FIREBALL_RADIUS), "Fireball shows its actual explosion radius")
    check(qa.area_preview.global_position.distance_to(qa.powder_guide.impact_position) < 0.1, "Explosion marker is centered on predicted impact")
    var target: Vector2 = qa.powder_guide.impact_position
    for point in qa.powder_guide.points:
        check(absf(point.y) < 0.01, "A horizontal Fireball prediction has no gravity")
    qa.skill_aim[0] = Vector2(0, -100)
    qa._update_camera_and_pointer(0.01)
    check(not qa.powder_guide.impact_found and not qa.area_preview.visible, "A projectile that expires without contact shows no explosion marker")
    qa.skill_aim[0] = Vector2(100, 0)
    qa._update_camera_and_pointer(0.01)
    qa.skill_time = qa.FIRE_PREP
    qa._release_fire(0)
    await create_timer(0.8).timeout
    var impact: AnimatedSprite2D
    for child in qa.get_children():
        if child is AnimatedSprite2D and child.animation == "fireball_impact":
            impact = child
    check(is_instance_valid(impact) and impact.global_position.distance_to(target) < 2.0, "Fireball impact matches the predicted contact")
    qa.cancel_skill()
    qa._fire_hit(enemy, 4.0, true)
    var status: Dictionary = qa.fire_status[enemy.get_instance_id()]
    var emitter: Node2D = status.fx
    await create_timer(0.8).timeout
    check(is_instance_valid(emitter) and emitter.get_child_count() > 0, "Burning emits individual particles")
    for child in emitter.get_children():
        check(child is AnimatedSprite2D and child.animation == "burn_particle", "Burning uses the approved single particle")
    qa._fire_hit(enemy, 4.0, true)
    check(qa.fire_status[enemy.get_instance_id()].fx == emitter, "Refreshing burn reuses one emitter")
    check(qa.fire_status[enemy.get_instance_id()].burn_left == 8.0, "Refreshing burn resets its duration")
    qa.fire_status[enemy.get_instance_id()].burn_left = 0.01
    qa._advance_fire_status(0.02)
    await process_frame
    check(not is_instance_valid(emitter), "Expiry removes the emitter and its particles")
    qa._begin_fire(2)
    qa.fire_target_valid = true
    qa.fire_target = qa.body.global_position + Vector2(-100, 0)
    qa._step_skill(0.01)
    check(qa.facing == -1, "Ground-targeted casting faces its target while held")
    qa.cancel_skill()
    print("FIRE_AIM_BURNING_PARTICLE failures: ", failures)
    qa.queue_free()
    quit(1 if failures else 0)
