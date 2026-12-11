extends SceneTree

func _initialize() -> void:
    call_deferred("run")

func run() -> void:
    var stage = load("res://scenes/stages/ancient_forest/Stage1QA.tscn").instantiate()
    root.add_child(stage)
    await process_frame
    assert(stage.activate_character(0))
    var managers: Array = []
    for offset in [-220, 220]:
        var manager = load("res://scripts/game_terrain_monsters.gd").new()
        stage.add_child(manager)
        manager.spawn(0, stage.player, false)
        manager._finish_appearance()
        manager.monster_owner.global_position = stage.player.body.global_position + Vector2(offset, 0)
        managers.append(manager)
    for frame in range(100): await physics_frame
    assert(managers[0].modulate.a < 0.1)
    assert(managers[1].modulate.a > 0.9)
    var perception = preload("res://scripts/terrain_perception.gd")
    perception.update(stage, stage.player.body, -1, 0.05)
    assert(is_equal_approx(stage.perception_delay, 0.05))
    assert(managers[0].modulate.a < 0.1 and managers[1].modulate.a > 0.75)
    perception.update(stage, stage.player.body, -1, 0.05)
    assert(stage.perception_delay == 0.0)
    perception.update(stage, stage.player.body, -1, 0.1)
    assert(managers[0].modulate.a > 0.8 and managers[1].modulate.a > 0.4)
    perception.update(stage, stage.player.body, -1, 0.4)
    assert(managers[0].modulate.a > 0.95 and managers[1].modulate.a < 0.1)
    stage.free()
    print("STAGE1_PERCEPTION_MULTIPLE_OK")
    quit()
