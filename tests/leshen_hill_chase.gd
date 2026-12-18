extends SceneTree
func _initialize() -> void: run.call_deferred()
func run() -> void:
    var arena = load("res://scenes/qa/monsters/boss/set1/set1boss.tscn").instantiate()
    root.add_child(arena)
    arena._set_ai(true)
    arena.leshen.global_position = Vector2(1984, 384)
    arena.leshen.facing = -1
    arena.leshen.health = arena.leshen.max_health * 0.4
    # Start above the downhill slope, below the boss's starting ledge after landing.
    arena.player.body.global_position = Vector2(1760, 448)
    var ai = arena.boss_ai
    ai.encountered = true
    ai.memory = 10.0
    ai.last_seen = arena.player.body.global_position
    ai.claw_cd = 99.0; ai.thorn_cd = 99.0
    ai.root_cd = 99.0; ai.charge_cd = 99.0; ai.scream_timer = 99.0
    var lowest := 384.0
    for i in range(210):
        await physics_frame
        lowest = maxf(lowest, arena.leshen.global_position.y)
    if lowest < 420.0 or arena.leshen.global_position.x > 1850.0:
        push_error("Leshen failed to descend and chase a player on the hill: %s, lowest %s" % [arena.leshen.global_position, lowest]); quit(1); return
    print("Leshen descended from the platform and pursued the hill target")
    arena.free()
    quit(0)
