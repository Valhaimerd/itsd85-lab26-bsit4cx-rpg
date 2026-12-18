extends SceneTree
func _initialize() -> void: run.call_deferred()
func run() -> void:
    var arena = load("res://scenes/qa/monsters/boss/set1/set1boss.tscn").instantiate()
    root.add_child(arena)
    arena.leshen.global_position = Vector2(300, 512)
    arena.leshen.facing = 1
    arena.leshen.health = 1000
    arena.player.body.global_position = Vector2(850, 512)
    arena._block(Vector2(520, 200), Vector2(400, 32))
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
    for i in range(180):
        await physics_frame
        if arena.leshen.velocity.y < -10.0: jumped = true
    if jumped or arena.leshen.global_position.x > 460:
        push_error("Leshen attempted an obstructed firewall jump: %s" % arena.leshen.global_position); quit(1); return
    wall.queue_free()
    var resumed := false
    for i in range(120):
        await physics_frame
        if arena.leshen.global_position.x > 520:
            resumed = true
            break
    if not resumed:
        push_error("Leshen did not resume pursuit after the firewall disappeared"); quit(1); return
    print("Leshen waits at a firewall when his body cannot clear the ceiling")
    arena.free()
    quit(0)
