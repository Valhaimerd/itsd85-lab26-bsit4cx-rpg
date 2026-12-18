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
    assert(qa.wall_window == 0.0 and qa.wall_cast_active and is_zero_approx(qa.skill_cooldowns[3]), "Closing the window keeps the skill active while walls remain")
    assert(not qa._eligible(3) and not qa._place_wall(Vector2(1300, 400)))
    var active_walls: Array = qa.walls.duplicate()
    for i in range(active_walls.size() - 1):
        active_walls[i]._physics_process(active_walls[i].remaining)
    qa._advance_wall_window(0.0)
    assert(qa.walls.size() == 1 and is_zero_approx(qa.skill_cooldowns[3]))
    var last_wall = qa.walls[0]
    last_wall._physics_process(last_wall.remaining)
    qa._advance_wall_window(0.0)
    assert(not qa.wall_cast_active and is_equal_approx(qa.skill_cooldowns[3], 12.0), "The last wall's expiration starts the full cooldown")
    print("Fire Phase 2 wall behavior passed")
    qa.queue_free()
    quit()
