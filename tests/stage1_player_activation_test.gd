extends SceneTree

func _initialize() -> void:
    call_deferred("run")

func run() -> void:
    for index in range(8):
        var stage = load("res://scenes/stages/ancient_forest/Stage1QA.tscn").instantiate()
        root.add_child(stage)
        await process_frame
        assert(stage.activate_character(index))
        await physics_frame
        assert(stage.player.selected == index)
        assert(stage.player.current.name == stage.player.NAMES[index])
        assert(not stage.player.has_node("TestEnemy"))
        assert(not stage.player.has_node("TestEnemy2"))
        assert(stage.player.body.global_position.x >= 0.0)
        stage.free()
    print("STAGE1_PLAYER_ACTIVATION_OK")
    quit()
