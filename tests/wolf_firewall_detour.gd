extends SceneTree

func _initialize() -> void:
    run.call_deferred()

func run() -> void:
    var arena = preload("res://tests/fixtures/set1_mobs_mechanics.tscn").instantiate()
    root.add_child(arena)
    current_scene = arena
    arena._block(Vector2(460, 384.5), Vector2(350, 1), true)
    var map: RefCounted = arena.navigation_map
    var deadline := Time.get_ticks_msec() + 15000
    while not map.prepare_profile(arena.monster_owner.navigator.profile):
        if Time.get_ticks_msec() >= deadline:
            push_error("Wolf detour profile timed out")
            quit(1)
            return
        await physics_frame
    for direction: float in [1.0, -1.0]:
        if not await check_detour(arena, direction):
            quit(1)
            return
    print("WOLF_LIVE_FIREWALL_DETOUR_OK")
    arena.queue_free()
    await process_frame
    quit()

func check_detour(arena: Node, direction: float) -> bool:
    arena._select_monster(0)
    var wolf = arena.monster_owner
    wolf.position = Vector2(384.0 if direction > 0.0 else 630.0, 511)
    wolf.facing = direction
    wolf.cooldown = 30.0
    arena.player.body.position = Vector2(760.0 if direction > 0.0 else 258.0, 511)
    arena.player.wall_window = 0.0
    arena.player.skill_cooldowns[3] = 0.0
    if not arena.player._place_wall(Vector2(500, 512)):
        push_error("Fire Mage could not place the wall on the ground")
        return false
    var wall = arena.player.walls.back()
    var sought := false
    var used_bridge := false
    var crossed := false
    for frame in range(450):
        await physics_frame
        sought = sought or wolf.navigator.detour_requested
        used_bridge = used_bridge or (wolf.is_on_floor() and absf(wolf.position.y - 384.0) < 2.0)
        if wolf.is_on_floor() and absf(wolf.position.y - 512.0) < 2.0 and (wolf.position.x - 500.0) * direction > 50.0:
            crossed = true
            break
        if not is_instance_valid(wall):
            break
    var passed := sought and used_bridge and crossed and is_instance_valid(wall)
    if not passed:
        push_error("Wolf detour from %.0f: planned %s, bridge %s, crossed %s, end %s" % [direction, sought, used_bridge, crossed, wolf.position])
    if is_instance_valid(wall): wall.queue_free()
    await process_frame
    return passed
