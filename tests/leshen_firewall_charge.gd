extends SceneTree
func _initialize() -> void: run.call_deferred()
func run() -> void:
    var arena = load("res://scenes/qa/monsters/LeshenControlArena.tscn").instantiate()
    root.add_child(arena)
    arena.leshen.global_position = Vector2(300, 512)
    arena.leshen.facing = 1
    arena.leshen.health = 1000
    arena.player.body.global_position = Vector2(850, 512)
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
    arena.boss_ai.charge_remaining = 4.0
    arena.boss_ai.scream_timer = 99.0
    var jumped := false
    var crossed := false
    for i in range(240):
        await physics_frame
        if arena.leshen.velocity.y < -10.0: jumped = true
        if arena.leshen.global_position.x > 600:
            crossed = true
            break
    if not jumped or not crossed:
        push_error("Charging Leshen failed to jump the firewall: %s" % arena.leshen.global_position); quit(1); return
    print("Charging Leshen jumped and crossed the firewall")
    arena.free()
    quit(0)
