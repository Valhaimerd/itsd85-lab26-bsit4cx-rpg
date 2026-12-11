extends SceneTree
func _initialize(): run.call_deferred()
func run():
    var arena = load("res://scenes/qa/combat/GameTerrainQA.tscn").instantiate()
    arena.initial_class = 0
    root.add_child(arena)
    await process_frame
    for index in range(10):
        arena.select_monster(index)
        if is_instance_valid(arena.monster_manager.leshen_ai):
            for phase in range(3): arena.monster_manager.monster_owner._on_finished()
        else:
            arena.monster_manager._finish_appearance()
        var manager = arena.monster_manager
        var actor = manager.monster_owner
        actor.receive_test_hit(1000.0)
        assert(not actor.alive and actor.get_node("WolfHurtbox").collision_layer == 0)
        actor.sprite.speed_scale = 100.0
        for step in range(10): await process_frame
        assert(manager.corpse_tween != null, "death animation did not finish")
        manager.corpse_tween.pause()
        manager.corpse_tween.custom_step(maxf(0.0, 7.9 - manager.corpse_tween.get_total_elapsed_time()))
        assert(is_instance_valid(actor) and actor.sprite.self_modulate.a > 0.99)
        manager.corpse_tween.custom_step(0.6)
        assert(is_instance_valid(actor) and actor.sprite.self_modulate.a < 0.6 and actor.sprite.self_modulate.a > 0.3)
        manager.corpse_tween.custom_step(0.6)
        assert(actor.is_queued_for_deletion())
    arena.select_monster(10)
    if is_instance_valid(arena.monster_manager.leshen_ai):
        for phase in range(3): arena.monster_manager.monster_owner._on_finished()
    else:
        arena.monster_manager._finish_appearance()
    var boss = arena.monster_manager.monster_owner
    boss.receive_test_hit(1000.0)
    boss.sprite.speed_scale = 100.0
    for step in range(20): await process_frame
    assert(is_instance_valid(boss) and arena.monster_manager.corpse_tween == null)
    print("Death hold, fade and Leshen corpse passed")
    arena.free()
    quit()


