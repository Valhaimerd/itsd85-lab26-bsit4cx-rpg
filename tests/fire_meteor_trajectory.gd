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
    var viewport: Viewport = qa.get_viewport()
    var screen_top: float = (viewport.get_canvas_transform().affine_inverse() * viewport.get_visible_rect().position).y
    qa.meteor_jobs.append({"delay": 0.0, "target": Vector2(720, 560), "approach": 1.0})
    qa.meteor_jobs.append({"delay": 0.0, "target": Vector2(300, 560), "approach": -1.0})
    qa._advance_meteors(0.01)
    var meteors: Array[Node] = []
    for child in qa.get_children():
        if child.get_script() == qa.FIRE_EFFECT and child.kind == "meteor":
            meteors.append(child)
    check(meteors.size() == 2, "Both aimed Meteors must launch")
    if meteors.size() == 2:
        for meteor in meteors:
            check(absf(meteor.velocity.length() - 1710.0) < 0.1, "Meteor speed must be 1.8 times 950 units/second")
            check(absf(absf(meteor.velocity.x / meteor.velocity.y) - 1.6) < 0.01, "Meteor must follow the shallower diagonal")
            var native_angle: float = 3.0 * PI / 4.0 if meteor.visual.flip_h else PI / 4.0
            check(absf(angle_difference(native_angle + meteor.visual.rotation, meteor.velocity.angle())) < 0.01, "Meteor art and trail must point along the flight path")
            check(meteor.global_position.y <= screen_top - 200.0, "Meteor must spawn well above the visible screen")
            check(meteor.remaining > meteor.global_position.distance_to(meteor.target) / meteor.velocity.length(), "Meteor lifetime must allow it to reach the ground")
        check(meteors[0].velocity.x > 0.0 and meteors[1].velocity.x < 0.0, "Trajectory must mirror with the target side")
    for meteor in meteors:
        meteor.queue_free()
    qa.set_physics_process(false)
    var camera: Camera2D = qa.get_node("Camera2D")
    camera.zoom = Vector2(2.0, 2.0)
    camera.global_position = Vector2(1600, 200)
    camera.force_update_scroll()
    await process_frame
    var zoomed_top: float = (viewport.get_canvas_transform().affine_inverse() * viewport.get_visible_rect().position).y
    qa.meteor_jobs.append({"delay": 0.0, "target": Vector2(1700, 560), "approach": 1.0})
    qa._advance_meteors(0.01)
    var zoomed_meteor: Node2D
    for child in qa.get_children():
        if child.get_script() == qa.FIRE_EFFECT and child.kind == "meteor" and not child.is_queued_for_deletion():
            zoomed_meteor = child
    check(is_instance_valid(zoomed_meteor) and zoomed_meteor.global_position.y <= zoomed_top - 200.0, "Spawn margin must follow the camera when zoomed or moved")
    print("FIRE_METEOR_TRAJECTORY failures: ", failures)
    qa.queue_free()
    quit(1 if failures else 0)
