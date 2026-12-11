extends SceneTree
func _initialize() -> void: run.call_deferred()
func run() -> void:
    var arena = load("res://scenes/qa/monsters/LeshenControlArena.tscn").instantiate()
    root.add_child(arena)
    arena._switch_map()
    var profile: Dictionary = arena.boss_ai.navigator.profile
    while not arena.navigation_map.prepare_profile(profile): await physics_frame
    var path: Dictionary = arena.navigation_map.query_static(profile, Vector2(960, 512), Vector2(1216, 384))
    if path.status != "ready" or path.goal_position.distance_to(Vector2(1216, 384)) > 4.0:
        push_error("Map 2 raised platform is not reachable in the route graph")
        quit(1)
        return
    arena._set_ai(true)
    arena.leshen.global_position = Vector2(1400, 200)
    arena.player.body.global_position = Vector2(1300, 512)
    for i in range(2): await physics_frame
    arena.boss_ai.thorn_cd = 99.0
    arena.boss_ai.scream_timer = 99.0
    arena.boss_ai.encountered = true
    arena.boss_ai.last_seen = arena.player.body.global_position
    arena.boss_ai.memory = 10.0
    arena.leshen.ai_air_axis = 1.0
    arena.boss_ai._physics_process(1.0 / 60.0)
    if arena.leshen.is_on_floor() or arena.leshen.ai_axis != 0.0:
        push_error("Leshen continued past the target or reversed while airborne")
        quit(1)
        return
    arena.leshen.global_position = Vector2(950, 512)
    arena.leshen.velocity = Vector2.ZERO
    arena.player.body.global_position = Vector2(1150, 384)
    arena.player.body.velocity = Vector2.ZERO
    arena.leshen.facing = 1
    arena.boss_ai.last_seen = arena.player.body.global_position
    arena.boss_ai.memory = 10.0
    arena.boss_ai.navigator.cancel_route()
    var closest := INF
    for i in range(240):
        await physics_frame
        closest = minf(closest, arena.leshen.global_position.distance_to(arena.player.body.global_position))
    if closest > 180.0:
        push_error("Leshen did not approach the player on map 2's raised platform: %s" % closest)
        quit(1)
        return
    arena._switch_map()
    arena._set_ai(true)
    arena.leshen.global_position = Vector2(1100, 512)
    arena.player.body.global_position = Vector2(950, 640)
    arena.leshen.facing = -1
    arena.boss_ai.encountered = true
    arena.boss_ai.last_seen = arena.player.body.global_position
    arena.boss_ai.memory = 10.0
    arena.boss_ai.scream_timer = 99.0
    arena.boss_ai.charge_remaining = 4.0
    var lowest := 512.0
    var charged := false
    for i in range(180):
        await physics_frame
        lowest = maxf(lowest, arena.leshen.global_position.y)
        charged = charged or absf(arena.leshen.velocity.x) > arena.leshen.SPEED + 0.1
    if lowest < 620.0 or not charged:
        push_error("Charging Leshen did not reach the player below the bridge: %s" % lowest)
        quit(1)
        return
    print("Leshen charge routes between levels and map 2 includes its raised platform")
    arena.free()
    quit(0)
