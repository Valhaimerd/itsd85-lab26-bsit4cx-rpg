extends SceneTree
func _initialize(): run.call_deferred()
func run():
    var arena = load("res://scenes/qa/combat/GameTerrainQA.tscn").instantiate()
    arena.initial_class = 0
    root.add_child(arena)
    await process_frame
    for i in [0,3,4,10]:
        arena.select_monster(i)
        arena.monster_manager._finish_appearance()
        var actor = arena.monster_manager.monster_owner
        actor.apply_poison(3.0)
        var poison = actor.get_node_or_null("MonsterPoisonStatus")
        if i == 3:
            assert(poison == null)
            continue
        assert(poison != null)
        poison.set_physics_process(false)
        var before: float = actor.health
        poison._physics_process(0.5)
        actor.apply_poison(3.0)
        poison._physics_process(0.5)
        assert(is_equal_approx(actor.health, before - 1.0))
        poison._physics_process(0.5)
        assert(is_equal_approx(actor.health, before - 2.0))
        poison._physics_process(1.5)
        assert(is_equal_approx(actor.health, before - 5.0))
        assert(is_equal_approx(poison.remaining, 0.5))
        poison._physics_process(0.5)
        assert(is_equal_approx(actor.health, before - 6.0))
    print("MONSTER_POISON_STACKS_OK Wolf, Spider immunity, Wisp and Leshen")
    arena.free()
    quit()
