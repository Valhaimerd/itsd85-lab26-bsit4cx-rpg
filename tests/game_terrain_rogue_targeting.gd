extends SceneTree
func _initialize(): run.call_deferred()
func run():
    var scene = load("res://scenes/qa/combat/GameTerrainQA.tscn").instantiate()
    scene.initial_class = 0
    root.add_child(scene)
    await process_frame
    scene.switch_class(1)
    for index in [0, 10]:
        scene.select_monster(index)
        if is_instance_valid(scene.monster_manager.leshen_ai):
            for phase in range(3): scene.monster_manager.monster_owner._on_finished()
        else:
            scene.monster_manager._finish_appearance()
        var enemy = scene.monster_manager.monster_owner
        enemy.facing = -1
        scene.active.body.global_position = enemy.global_position + Vector2(-180, 0)
        for j in range(30): await physics_frame
        var rogue = scene.active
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
    print("Rogue target lock, teleport and root passed for Wolf and Leshen")
    scene.free()
    quit()
