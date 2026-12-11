extends SceneTree
func _initialize(): run.call_deferred()
func run():
    var arena = load("res://scenes/qa/combat/GameTerrainQA.tscn").instantiate()
    arena.initial_class = 0
    root.add_child(arena)
    await process_frame
    for index in [0,1,4,10]:
        arena.select_monster(index)
        if is_instance_valid(arena.monster_manager.leshen_ai):
            for phase in range(3): arena.monster_manager.monster_owner._on_finished()
        else:
            arena.monster_manager._finish_appearance()
        var enemy = arena.monster_manager.monster_owner
        arena.monster_manager.set_ai(true)
        for step in range(20): await physics_frame
        enemy.apply_stun(0.5)
        var x: float = enemy.global_position.x
        for step in range(15): await physics_frame
        assert(absf(enemy.global_position.x - x) < 1.0, "stun moved %d" % index)
        assert(not enemy.statuses.can_attack())
        for step in range(24): await physics_frame
        assert(enemy.statuses.can_attack())
    print("Stun stops Wolf, Boar, Wisp and Leshen and expires")
    arena.free()
    quit()
