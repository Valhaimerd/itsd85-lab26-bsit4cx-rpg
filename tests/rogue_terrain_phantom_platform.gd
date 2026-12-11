extends SceneTree

func _initialize() -> void:
    run.call_deferred()

func run() -> void:
    var arena = load("res://scenes/qa/characters/ClassTerrainQA.tscn").instantiate()
    arena.initial_class = 0
    root.add_child(arena)
    await process_frame
    arena.switch_class(1)
    var qa = arena.active
    await create_timer(0.2).timeout
    var projectile = load("res://scripts/rogue_test_projectile.gd").new()
    qa.add_child(projectile)
    projectile.launch(qa, Vector2(1490, 342), Vector2(500, 0), "dagger")
    for name in ["PlatformOne", "PlatformTwo", "PlatformThree"]:
        assert(not qa.has_node(name))
    await create_timer(0.3).timeout
    assert(is_instance_valid(projectile) and projectile.global_position.x > 1630.0)
    projectile.queue_free()
    var through = load("res://scripts/rogue_test_projectile.gd").new()
    qa.add_child(through)
    var dagger_impacts: Array[Vector2] = []
    through.impacted.connect(func(at: Vector2): dagger_impacts.append(at))
    through.launch(qa, Vector2(700, 400), Vector2(0, 500), "dagger")
    await create_timer(0.15).timeout
    assert(dagger_impacts.size() == 1 and absf(dagger_impacts[0].y - 432.0) < 2.0)
    var solid = load("res://scripts/rogue_test_projectile.gd").new()
    qa.add_child(solid)
    var impacts: Array[Vector2] = []
    solid.impacted.connect(func(at: Vector2): impacts.append(at))
    solid.launch(qa, Vector2(1000, 380), Vector2(0, 500), "dagger")
    await create_timer(0.2).timeout
    assert(impacts.size() == 1 and absf(impacts[0].y - 432.0) < 2.0)
    var powder = load("res://scripts/rogue_test_projectile.gd").new()
    qa.add_child(powder)
    var powder_impacts: Array[Vector2] = []
    powder.impacted.connect(func(at: Vector2): powder_impacts.append(at))
    powder.launch(qa, Vector2(700, 390), Vector2(0, 500), "sack")
    await create_timer(0.15).timeout
    assert(powder_impacts.size() == 1 and absf(powder_impacts[0].y - 432.0) < 2.0)
    print("ROGUE_TERRAIN_PHANTOM_PLATFORM_OK")
    arena.queue_free()
    await process_frame
    quit()
