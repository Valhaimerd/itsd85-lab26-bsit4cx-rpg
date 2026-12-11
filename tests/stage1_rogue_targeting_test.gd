extends SceneTree

func _initialize() -> void:
    call_deferred("run")

func run() -> void:
    var stage = load("res://scenes/stages/ancient_forest/Stage1QA.tscn").instantiate()
    root.add_child(stage)
    await process_frame
    assert(stage.activate_character(1))
    var manager = load("res://scripts/game_terrain_monsters.gd").new()
    stage.add_child(manager)
    manager.spawn(0, stage.player, false)
    manager._finish_appearance()
    var enemy = manager.monster_owner
    enemy.facing = -1
    stage.player.body.global_position = enemy.global_position + Vector2(-180, 0)
    for frame in range(30): await physics_frame
    var rogue = stage.player
    rogue.active_slot = -1
    rogue.transition = ""
    rogue.skill_cooldowns[3] = 0
    assert(rogue._commit_skill(3, Vector2.RIGHT, enemy.global_position, enemy))
    assert(rogue.skill_target == enemy and rogue.transition == "rogue_mutilate_dash")
    rogue.cancel_skill()
    rogue.active_slot = -1
    rogue.transition = ""
    rogue.skill_cooldowns[2] = 0
    assert(rogue._commit_skill(2, Vector2.RIGHT, enemy.global_position, enemy))
    assert(is_equal_approx(rogue.body.global_position.x, enemy.global_position.x + 70))
    assert(enemy.statuses.has_status("root"))
    stage.free()
    print("STAGE1_ROGUE_TARGETING_OK")
    quit()
