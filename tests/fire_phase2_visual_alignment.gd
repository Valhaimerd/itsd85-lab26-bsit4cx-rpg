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
    await create_timer(0.5).timeout

    qa._begin_fire(2)
    qa.skill_time = qa.FIRE_PREP
    qa.fire_target_valid = true
    qa.fire_target = qa.body.global_position + Vector2(300, 0)
    qa._release_fire(2)
    qa._advance_meteors(0.01)
    var right_meteor: Node2D
    for child in qa.get_children():
        if child.get_script() == qa.FIRE_EFFECT and child.kind == "meteor":
            right_meteor = child
    check(is_instance_valid(right_meteor) and right_meteor.velocity.x > 0.0, "Right-side Meteor must descend from the upper left")
    if is_instance_valid(right_meteor):
        var contact: Vector2 = right_meteor.visual.position + (Vector2(98 - 64, 109 - 64) * right_meteor.visual.scale).rotated(right_meteor.visual.rotation)
        check(contact.length() <= 1.0, "Meteor flight's visible leading edge must meet the ground at contact")
    qa.meteor_jobs.clear()
    if is_instance_valid(right_meteor):
        right_meteor.queue_free()
    qa.active_slot = -1
    qa.transition = ""
    qa._begin_fire(2)
    qa.skill_time = qa.FIRE_PREP
    qa.fire_target_valid = true
    qa.fire_target = qa.body.global_position + Vector2(-300, 0)
    qa._release_fire(2)
    qa._advance_meteors(0.01)
    var left_meteor: Node2D
    for child in qa.get_children():
        if child.get_script() == qa.FIRE_EFFECT and child.kind == "meteor" and not child.is_queued_for_deletion():
            left_meteor = child
    check(is_instance_valid(left_meteor) and left_meteor.velocity.x < 0.0, "Left-side Meteor must descend from the upper right")

    var ground: Vector2 = qa.body.global_position + Vector2(200, 0)
    qa._meteor_impact(ground)
    var impact: AnimatedSprite2D
    for child in qa.get_children():
        if child is AnimatedSprite2D and child.animation == "meteor_impact":
            impact = child
    check(is_instance_valid(impact) and absf(impact.global_position.y + (96.0 - 64.0) * impact.scale.y - ground.y) <= 1.0, "Meteor impact must start at the selected ground")

    qa.active_slot = -1
    qa.transition = ""
    qa._begin_fire(3)
    qa._update_fire_target(3, 0.01)
    check(qa.fire_target_valid and absf(qa.fire_target.y - qa.body.global_position.y) < 2.0, "Wall selector must project onto the ground")
    qa._update_camera_and_pointer(0.01)
    check(qa.target_cursor.visible and qa.range_preview.visible and not qa.area_preview.visible,
        "Wall retains its aiming cross and placement range guide")
    var tip: Vector2 = qa.current.to_global(Vector2(-24 if qa.current.flip_h else 24, -3))
    check(is_instance_valid(qa.fire_fx) and qa.fire_fx.global_position.distance_to(tip) <= 10.0, "Formation must appear at the staff tip")
    print("FIRE_PHASE2_VISUAL_ALIGNMENT failures: ", failures)
    qa.queue_free()
    quit(1 if failures else 0)
