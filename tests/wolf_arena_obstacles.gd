extends SceneTree

func _initialize() -> void:
    run.call_deferred()

func run() -> void:
    var arena = load("res://tests/fixtures/set1_mobs_mechanics.tscn").instantiate()
    root.add_child(arena)
    current_scene = arena
    await process_frame
    var wolf = arena.monster_owner
    arena.player.mode = "ghost"
    wolf.global_position = Vector2(1740, 384)
    wolf.velocity = Vector2.ZERO
    for i in range(10): await physics_frame
    arena.player.body.global_position = Vector2(1980, 384)
    arena.player.mode = "alive"
    wolf.facing = 1
    wolf.has_last_seen = false
    for i in range(250): await physics_frame
    assert(wolf.global_position.x > 1870, "Wolf did not cross from the ledge to the slope")
    assert(arena.player.test_health < 100, "Wolf did not reach the player")
    arena.player.mode = "ghost"
    wolf.global_position = Vector2(1570, 384)
    wolf.velocity = Vector2.ZERO
    wolf.state = "idle"
    wolf.jump_retry = 1.0
    for i in range(10): await physics_frame
    arena.player.body.global_position = Vector2(1450, 256)
    arena.player.body.velocity = Vector2.ZERO
    arena.player.mode = "alive"
    wolf.last_seen = arena.player.body.global_position
    wolf.has_last_seen = true
    wolf.lost_time = 0.0
    wolf.facing = -1
    wolf.cooldown = 10.0
    var first_jump := -1
    for i in range(120):
        await physics_frame
        if first_jump < 0 and wolf.velocity.y < -100.0: first_jump = i
    assert(first_jump >= 0 and first_jump < 120, "Wolf did not jump within two seconds")
    assert(wolf.global_position.y < 270 and wolf.global_position.x < 1536, "Wolf did not jump onto the solid tile")
    print("WOLF_LEDGE_AND_BLOCK_OK")
    arena.queue_free()
    await process_frame
    quit()
