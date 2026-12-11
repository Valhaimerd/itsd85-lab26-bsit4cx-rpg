extends SceneTree

const Player = preload("res://scripts/characters/shared/character_action_qa.gd")

func _initialize() -> void:
    call_deferred("run")

func run() -> void:
    for index in range(8):
        var player = Player.new()
        player.stage_character_index = index
        root.add_child(player)
        await process_frame
        assert(player.selected == index)
        assert(player.current.name == player.NAMES[index])
        assert(player.body != null)
        player.body.global_position.y = 1280.0
        assert(is_equal_approx(player._camera_base_y(), 1230.0))
        player.body.global_position.y = 1536.0
        assert(is_equal_approx(player._camera_base_y(), 1486.0))
        var count := 0
        for sprite in player.sprites:
            if sprite != null:
                count += 1
        assert(count == 1)
        assert(not player.select_character((index + 1) % 8))
        player.free()
    print("STAGE1_BASE_PLAYER_OK")
    quit()
