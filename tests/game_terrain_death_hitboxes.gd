extends SceneTree
func _initialize(): run.call_deferred()
func run():
    var arena = load("res://scenes/qa/combat/GameTerrainQA.tscn").instantiate()
    arena.initial_class = 0
    root.add_child(arena)
    await process_frame
    for i in range(11):
        arena.select_monster(i)
        if is_instance_valid(arena.monster_manager.leshen_ai):
            for phase in range(3): arena.monster_manager.monster_owner._on_finished()
        else:
            arena.monster_manager._finish_appearance()
        var monster = arena.monster_manager.monster_owner
        var area: Area2D = monster.get_node("DamageArea" if i == 10 else "WolfHurtbox")
        assert(area.collision_layer == 4)
        assert(monster.receive_test_hit(1000.0))
        assert(area.collision_layer == 0, "death hitbox %d" % i)
    print("All eleven death hurtboxes disabled")
    arena.free()
    quit()
