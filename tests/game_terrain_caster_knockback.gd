extends SceneTree

func _initialize() -> void:
    run.call_deferred()

func run() -> void:
    var arena = load("res://scenes/qa/combat/GameTerrainQA.tscn").instantiate()
    arena.initial_class = 0
    root.add_child(arena)
    await process_frame
    for class_index in [5, 6, 7, 4]:
        arena.switch_class(class_index)
        arena.select_monster(0)
        var actor = arena.active
        var manager = arena.monster_manager
        manager._finish_appearance()
        var enemy = manager.monster_owner
        enemy.health = 10000.0
        enemy.set_physics_process(false)
        enemy.collision_mask = 0
        actor.set_physics_process(false)
        await physics_frame
        enemy.global_position = actor.body.global_position + Vector2(60, 0)
        actor.facing = 1
        actor._release_daggers(Vector2.RIGHT)
        check_push(enemy, 24.0, 1.0, "Basic staff strike")
        match class_index:
            5:
                actor._fireball_impact(enemy.global_position + Vector2(-10, -20))
                check_push(enemy, 12.0, 1.0, "Fireball")
                actor._meteor_impact(enemy.global_position + Vector2(10, 0))
                check_push(enemy, 12.0, -1.0, "Meteor")
            6:
                actor._frost_projectile_hit(0, "icicle", enemy.global_position, enemy, 0.0, Vector2.LEFT)
                check_push(enemy, 2.0, -1.0, "Icicle")
                actor._frost_projectile_hit(2, "lance", enemy.global_position, enemy, 1.0, Vector2.RIGHT)
                check_push(enemy, 2.0, 1.0, "Ice Lance")
                actor._frost_nova(enemy.global_position + Vector2(10, 0))
                check_push(enemy, 2.0, -1.0, "Frost Nova")
                actor._blizzard_shard_hit(enemy, Vector2.RIGHT)
                check_push(enemy, 2.0, 1.0, "Blizzard")
            7:
                actor.fissile_cooldown = 100.0
                actor._arcane_hit(enemy, 5.0, -1.0)
                check_push(enemy, 2.0, -1.0, "Arcane skill")
                actor._arcane_hit(enemy, 5.0, 1.0)
                actor._arcane_hit(enemy, 5.0, 1.0)
                var motion = enemy.get_node("ClassHitKnockback")
                assert(is_equal_approx(motion.distance, 4.0), "rapid hits must accumulate")
                motion.remaining = 0.0
            4:
                actor.penance_impact(enemy.global_position + Vector2(10, -40), enemy)
                check_push(enemy, 2.0, -1.0, "Penance")
                actor.active_slot = 0
                actor.locked_recipient = enemy
                actor._deliver_cast()
                check_push(enemy, 2.0, 1.0, "Radiant Burst")
    arena.switch_class(2)
    arena.select_monster(0)
    await physics_frame
    await process_frame
    var archer = arena.active
    var archer_enemy = arena.monster_manager.monster_owner
    arena.monster_manager._finish_appearance()
    archer.archer_arrow_hit(archer_enemy, "basic", 1.0, 1.0)
    check_push(archer_enemy, 28.0, 1.0, "Basic arrow")
    archer.archer_arrow_hit(archer_enemy, "power", 1.0, -1.0)
    check_push(archer_enemy, 28.0, -1.0, "Power Shot arrow")
    archer.archer_arrow_hit(archer_enemy, "barrage", 1.0, 1.0)
    check_push(archer_enemy, 4.0, 1.0, "Barrage arrow")
    print("Caster skill knockback passed")
    arena.queue_free()
    await process_frame
    await physics_frame
    quit()

func check_push(enemy: Node, distance: float, direction: float, label: String) -> void:
    var motion = enemy.get_node_or_null("ClassHitKnockback")
    assert(motion != null and is_equal_approx(motion.distance, distance) and motion.direction == direction, label)
    motion.remaining = 0.0
