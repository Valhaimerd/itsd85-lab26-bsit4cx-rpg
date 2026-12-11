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

    qa.meteor_jobs.clear()
    qa.meteor_jobs.append({"delay": 0.0, "target": Vector2(1525, 448), "approach": 1.0})
    qa.meteor_jobs.append({"delay": 0.0, "target": Vector2(1590, 448), "approach": 1.0})
    qa.meteor_jobs.append({"delay": 0.0, "target": Vector2(1655, 448), "approach": 1.0})
    qa._advance_meteors(0.01)
    var landings: Array[Vector2] = []
    for child in qa.get_children():
        if child.get_script() == qa.FIRE_EFFECT and child.kind == "meteor" and not child.is_queued_for_deletion():
            landings.append(child.target)
    check(landings.size() == 3, "Three Meteors must still be launched")
    if landings.size() == 3:
        check(absf(landings[0].y - 448.0) < 1.0 and absf(landings[1].y - 448.0) < 1.0, "Meteor impacts within the platform must land on it")
        check(absf(landings[2].y - 560.0) < 1.0, "Meteor beyond the platform edge must land on the floor below")
    print("FIRE_METEOR_GROUND_CONTACT failures: ", failures)
    qa.queue_free()
    quit(1 if failures else 0)
