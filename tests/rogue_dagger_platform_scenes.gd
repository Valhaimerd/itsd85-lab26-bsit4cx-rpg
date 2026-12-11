extends SceneTree

func _initialize() -> void:
    run.call_deferred()

func verify(actor: Node, platform: StaticBody2D) -> bool:
    var shape: CollisionShape2D
    for child in platform.get_children():
        if child is CollisionShape2D and child.one_way_collision:
            shape = child
            break
    assert(is_instance_valid(shape) and shape.shape is RectangleShape2D)
    var center := shape.global_position
    var half_height: float = shape.shape.size.y * absf(shape.global_scale.y) * 0.5
    for direction in [-1, 1]:
        var impacts: Array[Vector2] = []
        var shot = preload("res://scripts/rogue_test_projectile.gd").new()
        actor.add_child(shot)
        shot.impacted.connect(func(at: Vector2): impacts.append(at))
        shot.launch(actor, center + Vector2(0, direction * (half_height + 45.0)), Vector2(0, -direction * 500.0), "dagger")
        for frame in range(30):
            await physics_frame
            if not is_instance_valid(shot): break
        if impacts.size() != 1 or absf(impacts[0].y - center.y) > half_height + 2.0:
            printerr("FAIL dagger platform contact from ", direction, " impacts=", impacts, " center=", center)
            return false
    return true

func run() -> void:
    var arena = load("res://scenes/qa/combat/GameTerrainQA.tscn").instantiate()
    arena.initial_class = 0
    root.add_child(arena)
    await process_frame
    arena.switch_class(1)
    await physics_frame
    if not await verify(arena.active, arena.active.get_node("SoftPlatform")):
        quit(1)
        return
    print("GAMETERRAIN_DAGGER_PLATFORM_OK")
    arena.free()
    var stage = load("res://scenes/stages/ancient_forest/Stage1QA.tscn").instantiate()
    root.add_child(stage)
    await process_frame
    assert(stage.activate_character(1))
    await physics_frame
    if not await verify(stage.player, stage.get_node("Terrain/15_10")):
        quit(1)
        return
    print("STAGE1_DAGGER_PLATFORM_OK")
    stage.free()
    quit()
