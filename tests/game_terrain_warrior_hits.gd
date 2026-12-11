extends SceneTree
func _initialize(): run.call_deferred()
func run():
    var scene = load("res://scenes/qa/combat/GameTerrainQA.tscn").instantiate()
    scene.initial_class = 0
    root.add_child(scene)
    await process_frame
    for i in [0, 10]:
        scene.select_monster(i)
        if is_instance_valid(scene.monster_manager.leshen_ai):
            for phase in range(3): scene.monster_manager.monster_owner._on_finished()
        else:
            scene.monster_manager._finish_appearance()
        var enemy = scene.monster_manager.monster_owner
        enemy.global_position = scene.active.body.global_position + Vector2(60, 0)
        scene.active.facing = 1
        var before: float = enemy.health
        scene.active._hit_enemy(10.0, false, false)
        assert(enemy.health < before)
    print("Warrior melee hits Wolf and Leshen")
    scene.free()
    quit()
