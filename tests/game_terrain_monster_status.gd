extends SceneTree
func _initialize(): run.call_deferred()
func run():
    var arena = load("res://scenes/qa/combat/GameTerrainQA.tscn").instantiate()
    arena.initial_class = 0
    root.add_child(arena)
    await process_frame
    for index in range(11):
        arena.select_monster(index)
        if is_instance_valid(arena.monster_manager.leshen_ai):
            for phase in range(3): arena.monster_manager.monster_owner._on_finished()
        else:
            arena.monster_manager._finish_appearance()
        var enemy = arena.monster_manager.monster_owner
        enemy.apply_root(2.0)
        assert(enemy.statuses.has_status("root"), "root %d" % index)
        assert(is_instance_valid(enemy.statuses.visuals.get("root")))
        enemy.apply_stun(1.0)
        assert(not enemy.statuses.can_attack())
        assert(is_instance_valid(enemy.statuses.visuals.get("stun")))
        enemy.apply_slow(3.0, 0.5)
        enemy.statuses._physics_process(1.0)
        assert(enemy.statuses.can_attack())
        assert(enemy.statuses.movement_multiplier() == 0.0)
        enemy.statuses._physics_process(1.0)
        assert(is_equal_approx(enemy.statuses.movement_multiplier(), 0.5))
        enemy.apply_freeze(1.0)
        assert(enemy.statuses.has_status("freeze") == (index != 10), "freeze %d" % index)
        enemy.statuses.clear_all()
    for index in range(11):
        arena.select_monster(index)
        if is_instance_valid(arena.monster_manager.leshen_ai):
            for phase in range(3): arena.monster_manager.monster_owner._on_finished()
        else:
            arena.monster_manager._finish_appearance()
        var enemy = arena.monster_manager.monster_owner
        for step in range(10): await physics_frame
        enemy.apply_root(1.0)
        arena.monster_manager.set_ai(true)
        var start: float = enemy.global_position.x
        for step in range(20): await physics_frame
        assert(absf(enemy.global_position.x - start) < 1.0, "root movement %d" % index)
        enemy.apply_stun(1.0)
        assert(not enemy.statuses.can_attack())
        arena.monster_manager.set_ai(false)
    print("Monster statuses and root movement passed")
    arena.free()
    quit()
