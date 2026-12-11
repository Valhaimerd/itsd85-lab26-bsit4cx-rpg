extends SceneTree

func _initialize() -> void:
    call_deferred("run")

func run() -> void:
    var packed := load("res://tests/fixtures/class_qa/FireMageSkillQA.tscn") as PackedScene
    if packed == null:
        push_error("Fire Mage Phase 2 scene is missing")
        quit(1)
        return
    var qa = packed.instantiate()
    root.add_child(qa)
    await physics_frame
    await physics_frame
    assert(qa.selected == 5, "Fire Mage must be selected")
    assert(qa.wall_remaining == 0 and qa.wall_window == 0.0, "Window starts only on placement")
    qa._place_wall(Vector2(900, 400))
    assert(qa.wall_remaining == 3 and is_equal_approx(qa.wall_window, 6.0), "First wall starts the window")
    assert(not qa._place_wall(Vector2(900, 400)), "Identical wall placement must fail")
    assert(not qa._place_wall(Vector2(979, 400)), "Overlapping damage zones must fail")
    assert(qa.wall_remaining == 3, "Rejected placement must not spend a wall")
    assert(not qa._wall_overlaps(Vector2(980, 400)), "Touching edges are valid")
    assert(not qa._wall_overlaps(Vector2(900, 280)), "Separate vertical levels are valid")
    qa._place_wall(Vector2(1000, 400))
    qa._place_wall(Vector2(1100, 400))
    qa._place_wall(Vector2(1200, 400))
    assert(qa.wall_remaining == 0 and qa.walls.size() == 4, "Four independent walls")
    qa._place_wall(Vector2(1300, 400))
    assert(qa.walls.size() == 4, "Cannot place a fifth wall")
    qa._advance_wall_window(6.1)
    assert(qa.wall_window == 0.0 and qa.skill_cooldowns[3] > 0.0, "Cooldown starts when the window ends")
    print("Fire Phase 2 wall behavior passed")
    qa.queue_free()
    quit()
