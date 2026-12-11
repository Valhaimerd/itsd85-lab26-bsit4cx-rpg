extends SceneTree

func _initialize() -> void:
    call_deferred("run")

func run() -> void:
    for index in range(8):
        var stage = load("res://scenes/stages/ancient_forest/Stage1QA.tscn").instantiate()
        root.add_child(stage)
        await process_frame
        assert(stage.activate_character(index))
        for frame in range(8): await physics_frame
        var player = stage.player
        var enemies: Array = []
        for enemy_index in range(2):
            var manager = load("res://scripts/game_terrain_monsters.gd").new()
            stage.add_child(manager)
            manager.spawn(0, player, false)
            manager._finish_appearance()
            manager.monster_owner.global_position = player.body.global_position + Vector2(140 + enemy_index * 50, 0)
            enemies.append(manager.monster_owner)
        var hp: float = player.test_health
        var event := InputEventKey.new()
        event.pressed = true
        event.physical_keycode = KEY_H
        player._input(event)
        assert(player.test_health == hp)
        event.physical_keycode = KEY_R
        player.test_health = hp - 10.0
        player._input(event)
        assert(player.test_health == hp - 10.0)
        Input.action_press("qa_down")
        await physics_frame
        Input.action_release("qa_down")
        assert(player.mode == "alive")
        Input.action_press("qa_attack")
        for frame in range(10): await physics_frame
        Input.action_release("qa_attack")
        var actions := ["qa_skill_weapon", "qa_skill_1", "qa_skill_2", "qa_skill_3"]
        for slot in range(actions.size()):
            var action: String = actions[slot]
            player.transition = ""
            player.current.play("idle")
            if "active_slot" in player:
                player.active_slot = -1
            player.skill_cooldowns[slot] = 0.0
            var activated := false
            Input.action_press(action)
            if player.has_method("set_skill_aim"):
                player.set_skill_aim(slot, Vector2(70, 30), enemies[0].global_position)
            for frame in range(5):
                await physics_frame
                if player.transition != "":
                    activated = true
            Input.action_release(action)
            for frame in range(20):
                await physics_frame
                if player.transition != "":
                    activated = true
            print("STAGE1_SKILL_SMOKE class=", index, " slot=", slot, " transition=", activated)
            if player.has_method("cancel_skill"):
                player.cancel_skill()
        stage.free()
    print("STAGE1_PLAYER_CONTROLS_OK")
    quit()
