extends SceneTree

func _initialize() -> void:
    run.call_deferred()

func run() -> void:
    var arena = load("res://scenes/qa/characters/ClassTerrainQA.tscn").instantiate()
    arena.initial_class = 0
    root.add_child(arena)
    await process_frame
    var qa = arena.active
    qa.set_physics_process(false)
    var perception = load("res://scripts/terrain_perception.gd")
    if qa.has_meta("_perception_ray_elapsed"):
        qa.remove_meta("_perception_ray_elapsed")
    if qa.has_meta("_perception_ray_origin"):
        qa.remove_meta("_perception_ray_origin")
    perception.update(qa, qa.body, 1, 0.01)
    assert(qa.has_meta("_perception_ray_origin"))
    perception.update(qa, qa.body, 1, 0.01)
    assert(float(qa.get_meta("_perception_ray_elapsed")) > 0.0)
    qa.body.global_position.x += 5.0
    perception.update(qa, qa.body, 1, 0.04)
    assert(float(qa.get_meta("_perception_ray_elapsed")) == 0.0)
    perception.update(qa, qa.body, 1, 0.3)
    assert(float(qa.get_meta("_perception_ray_elapsed")) == 0.0)
    print("PERCEPTION_RAY_THROTTLE_OK")
    arena.queue_free()
    await process_frame
    quit()
