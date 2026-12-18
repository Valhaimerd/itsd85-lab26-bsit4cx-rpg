extends SceneTree

func _initialize() -> void:
    run.call_deferred()

func run() -> void:
    var arena = preload("res://tests/fixtures/set1_mobs_mechanics.tscn").instantiate()
    root.add_child(arena)
    current_scene = arena
    arena._block(Vector2(420, 383), Vector2(968, 16))
    var wolf = arena.monster_owner
    var deadline := Time.get_ticks_msec() + 15000
    while not arena.navigation_map.prepare_profile(wolf.navigator.profile):
        if Time.get_ticks_msec() >= deadline:
            push_error("Wolf ceiling profile timed out")
            quit(1)
            return
        await physics_frame
    wolf.position = Vector2(400, 511)
    wolf.facing = 1
    wolf.cooldown = 30.0
    arena.player.body.position = Vector2(760, 511)
    if not arena.player._place_wall(Vector2(520, 512)):
        push_error("Fire Mage could not place the wall under the ceiling")
        quit(1)
        return
    var wall = arena.player.walls.back()
    var reached_contact := false
    for frame in range(120):
        await physics_frame
        if wolf.navigator.last_failure == "wall at contact":
            reached_contact = true
            break
    var held := reached_contact
    for frame in range(22):
        await physics_frame
        held = held and wolf.is_on_floor() and absf(wolf.position.x - 473.0) <= 6.0
    wall.remaining = 0.03
    var resumed := false
    for frame in range(130):
        await physics_frame
        if wolf.position.x > 573.0:
            resumed = wolf.is_on_floor()
            break
    if not held or not resumed:
        push_error("Wolf ceiling: held %s, resumed %s, end %s" % [held, resumed, wolf.position])
        quit(1)
        return
    print("WOLF_LIVE_FIREWALL_CEILING_OK")
    arena.queue_free()
    await process_frame
    quit()
