extends SceneTree

func _initialize() -> void:
    call_deferred("run")

func run() -> void:
    for index in range(8):
        var stage = load("res://scenes/stages/ancient_forest/Stage1QA.tscn").instantiate()
        root.add_child(stage)
        await process_frame
        assert(stage.activate_character(index))
        var light = stage.player.body.get_node_or_null("CharacterLight")
        assert(light is PointLight2D)
        assert(light.shadow_enabled and is_equal_approx(light.texture_scale, 1.4))
        assert(light.position == Vector2(0, -42))
        assert(is_equal_approx(light.energy, 0.63))
        stage.free()
    print("STAGE1_PLAYER_LIGHT_OK")
    quit()
