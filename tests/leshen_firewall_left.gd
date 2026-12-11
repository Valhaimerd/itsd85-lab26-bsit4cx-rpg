extends SceneTree
func _initialize() -> void: run.call_deferred()
func run() -> void:
    var arena = load("res://scenes/qa/monsters/LeshenControlArena.tscn").instantiate()
    root.add_child(arena)
    arena.leshen.global_position = Vector2(740, 512)
    arena.leshen.facing = -1
    arena.leshen.health = 1000
    arena.player.body.global_position = Vector2(200, 512)
    var profile: Dictionary = arena.boss_ai.navigator.profile
    var deadline := Time.get_ticks_msec() + 15000
    while not arena.navigation_map.prepare_profile(profile):
        if Time.get_ticks_msec() >= deadline:
            push_error("Leshen navigation profile did not become ready")
            quit(1)
            return
        await physics_frame
    var wall = load("res://scripts/fire_test_effect.gd").new()
    arena.player.add_child(wall)
    wall.launch(arena.player, "wall", Vector2(520, 512))
    for i in range(5): await physics_frame
    arena._set_ai(true)
    arena.boss_ai.encountered = true
    arena.boss_ai.memory = 10.0
    arena.boss_ai.last_seen = arena.player.body.global_position
    arena.boss_ai.thorn_cd = 99.0; arena.boss_ai.claw_cd = 99.0; arena.boss_ai.scream_timer = 99.0
    var jumped := false
    var crossed := false
    var launch_x := 0.0
    for i in range(300):
        await physics_frame
        if arena.leshen.global_position.x <= 600 and not jumped: wall.tick = 0.0
        if arena.leshen.velocity.y < -10.0 and not jumped:
            jumped = true
            launch_x = arena.leshen.global_position.x
        if arena.leshen.global_position.x < 440:
            crossed = true
            break
    if not jumped or not crossed or launch_x < 580 or launch_x > 620 or arena.leshen.health >= 1000:
        push_error("Leshen did not take firewall damage and jump from contact: jumped=%s crossed=%s launch=%s health=%s" % [jumped, crossed, launch_x, arena.leshen.health]); quit(1); return
    print("Leshen took firewall damage, jumped at left-facing contact and crossed")
    arena.free()
    quit(0)

