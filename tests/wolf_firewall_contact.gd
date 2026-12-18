extends SceneTree

func _initialize() -> void:
    run.call_deferred()

func run() -> void:
    var arena = load("res://tests/fixtures/set1_mobs_mechanics.tscn").instantiate()
    root.add_child(arena)
    current_scene = arena
    var wolf = arena.monster_owner
    while not arena.navigation_map.prepare_profile(wolf.navigator.profile): await physics_frame
    arena.player.body.position = Vector2(750, 512)
    wolf.position = Vector2(400, 512)
    wolf.facing = 1
    var wall = load("res://scripts/fire_test_effect.gd").new()
    arena.player.add_child(wall)
    wall.launch(arena.player, "wall", Vector2(520, 512))
    var contact := false
    for frame in range(120):
        await physics_frame
        if wolf.navigator.last_failure == "wall at contact":
            contact = true
            break
    assert(contact and wolf.position.x >= 467.0 and wolf.position.x <= 474.0)
    var damage_before_wait: float = wolf.health
    for frame in range(30):
        await physics_frame
        assert(wolf.position.x <= 474.0 and absf(wolf.position.y - 512.0) <= 1.0,
            "An unreachable wall keeps the Wolf grounded on the near side")
    assert(wolf.health < damage_before_wait and arena.navigation_map.graph_build_count == 1)
    print("WOLF_FIREWALL_SAFE_WAIT_OK")
    arena.queue_free()
    await process_frame
    quit()
