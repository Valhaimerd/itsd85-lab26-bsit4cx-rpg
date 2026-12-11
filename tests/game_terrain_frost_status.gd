extends SceneTree
func _initialize(): run.call_deferred()
func run():
    var arena = load("res://scenes/qa/combat/GameTerrainQA.tscn").instantiate()
    arena.initial_class = 0
    root.add_child(arena)
    await process_frame
    arena.switch_class(6)
    for index in [0, 10]:
        arena.select_monster(index)
        if is_instance_valid(arena.monster_manager.leshen_ai):
            for phase in range(3): arena.monster_manager.monster_owner._on_finished()
        else:
            arena.monster_manager._finish_appearance()
        var enemy = arena.monster_manager.monster_owner
        arena.active._apply_chill(enemy, 2.0)
        assert(enemy.statuses.has_status("slow"))
        arena.active._apply_freeze(enemy, 1.0)
        assert(enemy.statuses.has_status("freeze") == (index == 0))
        assert(is_instance_valid(enemy.statuses.visuals.get("slow")))
        arena.switch_class(0)
        assert(enemy.statuses.has_status("slow"))
        assert(is_instance_valid(enemy.statuses.visuals.get("slow")))
        enemy.statuses._physics_process(2.1)
        assert(not enemy.statuses.has_status("slow"))
        assert(not enemy.statuses.visuals.has("slow"))
        arena.switch_class(6)
    print("Frost slow and freeze immunity on monsters passed")
    arena.free()
    quit()
