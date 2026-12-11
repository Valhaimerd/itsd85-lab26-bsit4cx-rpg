extends SceneTree

func _initialize() -> void:
    run.call_deferred()

func run() -> void:
    var arena = load("res://scenes/qa/combat/GameTerrainQA.tscn").instantiate()
    arena.initial_class = 0
    root.add_child(arena)
    await process_frame
    arena.switch_class(5)
    var mage = arena.active
    mage.set_physics_process(false)
    for index in [0, 10]:
        arena.select_monster(index)
        var manager = arena.monster_manager
        if index == 10:
            for phase in range(3): manager.monster_owner._on_finished()
        else:
            manager._finish_appearance()
        var enemy = manager.monster_owner
        enemy.set_physics_process(false)
        enemy.collision_mask = 0
        await physics_frame
        for side in [1.0, -1.0]:
            mage.facing = side
            mage._begin_fire(1)
            mage.skill_time = mage.FIRE_PREP
            mage.skill_aim[1] = Vector2(side * 100.0, 0)
            mage._release_fire(1)
            var bounds = mage._enemy_bounds(enemy)
            enemy.global_position += mage._staff_tip_global() + Vector2(side * 160, 0) - bounds.get_center()
            var start: float = enemy.global_position.x
            var health: float = enemy.health
            mage._step_skill(0.25)
            var push = enemy.get_node_or_null("ClassHitKnockback")
            if index == 10:
                assert(push == null and enemy.health < health and is_equal_approx(enemy.global_position.x, start))
                mage.cancel_skill()
                continue
            assert(push != null and is_equal_approx(push.distance, 12.0) and is_equal_approx(push.duration, 0.2))
            push.set_physics_process(false)
            push._physics_process(0.2)
            assert(absf(enemy.global_position.x - start - side * 12.0) < 0.1, "six native pixels per hit")
            start = enemy.global_position.x
            mage._step_skill(0.25)
            assert(push.remaining > 0.0, "next damage tick must apply another push")
            push._physics_process(0.2)
            assert(absf(enemy.global_position.x - start - side * 12.0) < 0.1, "next hit must push six native pixels")
            mage.cancel_skill()
    print("Fire Breath pushes Wolf and damages Leshen without moving him")
    arena.free()
    await process_frame
    quit()
