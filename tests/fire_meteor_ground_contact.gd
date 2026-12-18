extends SceneTree

var failures := 0

func _initialize() -> void:
    run.call_deferred()

func check(condition: bool, message: String) -> void:
    if not condition:
        failures += 1
        push_error(message)

func run() -> void:
    var qa = load("res://tests/fixtures/class_qa/FireMageSkillQA.tscn").instantiate()
    root.add_child(qa)
    current_scene = qa
    await create_timer(0.5).timeout
    var ground := Vector2(1000, 560)
    var meteor = qa.FIRE_EFFECT.new()
    qa.add_child(meteor)
    meteor.launch(qa, "meteor", ground + Vector2(-220, -450), ground)
    var rock_contact: Vector2 = meteor.visual.position + (Vector2(98 - 64, 109 - 64) * meteor.visual.scale).rotated(meteor.visual.rotation)
    check(rock_contact.distance_to(Vector2.ZERO) <= 2.0, "Falling rock must meet the actual contact point")
    meteor.queue_free()
    var mirrored = qa.FIRE_EFFECT.new()
    qa.add_child(mirrored)
    mirrored.launch(qa, "meteor", ground + Vector2(220, -450), ground)
    var mirrored_contact: Vector2 = mirrored.visual.position + (Vector2(-(98 - 64), 109 - 64) * mirrored.visual.scale).rotated(mirrored.visual.rotation)
    check(mirrored_contact.distance_to(Vector2.ZERO) <= 2.0, "Mirrored falling rock must meet the actual contact point")
    mirrored.queue_free()

    qa._meteor_impact(ground)
    var impact: AnimatedSprite2D
    for child in qa.get_children():
        if child is AnimatedSprite2D and child.animation == "meteor_impact":
            impact = child
    check(is_instance_valid(impact), "Meteor impact should exist")
    if is_instance_valid(impact):
        var first_contact := impact.global_position + Vector2(74 - 64, 96 - 64) * impact.scale
        check(first_contact.distance_to(ground) <= 2.0, "Impact first frame must meet the same ground contact point")
        check(impact.z_index < 0, "Terrain must occlude impact fragments below its surface")
    qa._meteor_impact(ground, -1.0)
    var left_impact: AnimatedSprite2D
    for child in qa.get_children():
        if child is AnimatedSprite2D and child.animation == "meteor_impact" and child != impact:
            left_impact = child
    check(is_instance_valid(left_impact) and left_impact.flip_h, "Leftward Meteor impact must use its own approach direction")
    if is_instance_valid(left_impact):
        var left_contact := left_impact.global_position + Vector2(-(74 - 64), 96 - 64) * left_impact.scale
        check(left_contact.distance_to(ground) <= 2.0, "Mirrored impact must meet the same ground contact point")

    qa.body.global_position = Vector2(1370, 560)
    await physics_frame
    await physics_frame
    qa.set_skill_aim(2, Vector2(100, -30), Vector2(1590, 418))
    Input.action_press("qa_skill_2")
    await create_timer(0.95).timeout
    check(qa.fire_target_valid and qa.fire_target.is_equal_approx(Vector2(1590, 448)), "Meteor projects the selection onto the upper platform")
    check(qa.target_cursor.visible and qa.target_cursor.global_position.is_equal_approx(qa.fire_target),
        "Meteor places the aiming cross on the selected surface")
    check(qa.area_preview.visible and is_zero_approx(qa.area_preview.radius) and not qa.range_preview.visible,
        "Meteor shows a landing line during targeting")
    var has_platform := false
    var has_floor := false
    for segment: PackedVector2Array in qa.area_preview.landing_segments:
        for offset in segment:
            var sample: Vector2 = qa.area_preview.global_position + offset
            has_platform = has_platform or absf(sample.y - 448.0) < 2.0
            has_floor = has_floor or absf(sample.y - 560.0) < 2.0
    check(has_platform and has_floor, "Meteor previews landing space on both sides of the platform edge")

    Input.action_release("qa_skill_2")
    var landings: Dictionary = {}
    for _frame in range(60):
        for child in qa.get_children():
            if child.get_script() == qa.FIRE_EFFECT and child.kind == "meteor":
                landings[roundi(child.target.x)] = roundi(child.target.y)
        await physics_frame
    check(not qa.area_preview.visible and not qa.target_cursor.visible, "Meteor hides its preview after release")
    check(landings == {1525: 448, 1590: 448, 1655: 560}, "Three Meteors land on the surfaces shown by the preview")
    qa.queue_free()
    await process_frame
    await check_raised_solid_ledge()
    print("FIRE_METEOR_GROUND_CONTACT failures: ", failures)
    quit(1 if failures else 0)

func check_raised_solid_ledge() -> void:
    var arena = load("res://scenes/qa/characters/ClassSkillQA.tscn").instantiate()
    arena.initial_class = 5
    root.add_child(arena)
    current_scene = arena
    var qa = arena.active
    qa.body.global_position = Vector2(2480, 432)
    await physics_frame
    await physics_frame

    var center := Vector2(2780, 560)
    qa.set_skill_aim(2, Vector2(100, 40), center + Vector2.UP * 30.0)
    Input.action_press("qa_skill_2")
    await create_timer(0.95).timeout
    check(qa.fire_target_valid and qa.fire_target.is_equal_approx(center), "Meteor keeps the center on the lower shelf")
    var left_edge := Vector2(INF, INF)
    var right_edge := Vector2(-INF, INF)
    for segment: PackedVector2Array in qa.area_preview.landing_segments:
        for offset in segment:
            var point: Vector2 = qa.area_preview.to_global(offset)
            if point.x < left_edge.x:
                left_edge = point
            if point.x > right_edge.x:
                right_edge = point
    var impact_extent: float = qa.METEOR_SPACING + qa.METEOR_RADIUS
    check(left_edge.is_equal_approx(Vector2(center.x - impact_extent, 560)),
        "The landing guide includes the first Meteor's outer impact radius on the lower shelf")
    check(right_edge.is_equal_approx(Vector2(center.x + impact_extent, 432)),
        "The landing guide includes the third Meteor's outer impact radius on the higher solid ledge")

    Input.action_release("qa_skill_2")
    var impacts: Dictionary = {}
    for _frame in range(160):
        await physics_frame
        for child in qa.get_children():
            if child is AnimatedSprite2D and child.animation == "meteor_explosion":
                var contact: Vector2 = child.global_position + Vector2(0, 56 - 32) * child.scale
                impacts[roundi(contact.x)] = roundi(contact.y)
    check(impacts == {2715: 560, 2780: 560, 2845: 432},
        "The prepared volley lands two Meteors on the lower shelf and one on top of the solid ledge")
    arena.queue_free()
