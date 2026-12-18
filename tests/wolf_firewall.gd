extends SceneTree

func _initialize() -> void:
    run.call_deferred()

func run() -> void:
    var arena = load("res://tests/fixtures/set1_mobs_mechanics.tscn").instantiate()
    root.add_child(arena)
    current_scene = arena
    while not arena.navigation_map.ready:
        await physics_frame
    for direction: float in [1.0, -1.0]:
        arena._select_monster(0)
        var wolf = arena.monster_owner
        var deadline := Time.get_ticks_msec() + 15000
        while not arena.navigation_map.prepare_profile(wolf.navigator.profile):
            if Time.get_ticks_msec() >= deadline:
                push_error("Wolf navigation profile did not become ready")
                quit(1)
                return
            await physics_frame
        var start := Vector2(400.0 if direction > 0.0 else 626.0, 512.0)
        var wall_x := 520.0
        var target_x := 760.0 if direction > 0.0 else 260.0
        arena.player.body.global_position = Vector2(target_x, 512.0)
        arena.player.body.velocity = Vector2.ZERO
        wolf.global_position = start
        wolf.facing = direction
        wolf.cooldown = 30.0
        var wall = load("res://scripts/fire_test_effect.gd").new()
        arena.player.add_child(wall)
        wall.launch(arena.player, "wall", Vector2(wall_x, 512.0))
        var contact_x := wall_x - direction * 47.0
        var touched := false
        for frame in range(180):
            await physics_frame
            assert((wolf.global_position.x - contact_x) * direction <= 1.0, "Wolf crossed a physically unreachable wall")
            assert(absf(wolf.velocity.x) <= 120.01, "Wall traversal boosted movement")
            if (wolf.global_position.x - contact_x) * direction >= -6.0 and wolf.health < 35.0:
                touched = true
                break
        assert(touched, "Wolf must approach and take damage at real wall contact")
        wall.queue_free()
        var resumed := false
        for frame in range(180):
            await physics_frame
            if (wolf.global_position.x - wall_x) * direction >= 53:
                resumed = true
                break
        assert(resumed, "Wolf pursuit must resume when Wall of Flames fades")
    print("WOLF_FIREWALL_CONTACT_DAMAGE_AND_RESUME_OK")
    arena.queue_free()
    await process_frame
    quit()

