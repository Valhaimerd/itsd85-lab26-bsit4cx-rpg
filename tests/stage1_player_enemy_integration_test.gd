extends SceneTree

func _initialize() -> void:
    call_deferred("run")

func run() -> void:
    var stage = load("res://scenes/stages/ancient_forest/Stage1QA.tscn").instantiate()
    root.add_child(stage)
    await process_frame
    assert(stage.activate_character(0))
    var enemies: Array = []
    for index in range(2):
        var manager = load("res://scripts/game_terrain_monsters.gd").new()
        stage.add_child(manager)
        manager.spawn(0, stage.player, false)
        manager._finish_appearance()
        manager.monster_owner.global_position = stage.player.body.global_position + Vector2(35.0 + index * 12.0, 0)
        enemies.append(manager.monster_owner)
    await physics_frame
    var first_health: float = enemies[0].health
    var second_health: float = enemies[1].health
    stage.player._hit_enemy(10.0, false, true)
    assert(enemies[0].health < first_health)
    assert(enemies[1].health < second_health)
    stage.free()
    print("STAGE1_PLAYER_ENEMY_INTEGRATION_OK")
    quit()
