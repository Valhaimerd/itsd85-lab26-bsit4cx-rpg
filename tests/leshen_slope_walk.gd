extends SceneTree
func _initialize() -> void: run.call_deferred()
func run() -> void:
    var cases = [
        [0, Vector2(1320,512), Vector2(1830,512), false],
        [0, Vector2(1830,512), Vector2(1320,512), false],
        [1, Vector2(420,512), Vector2(950,512), false],
        [1, Vector2(950,512), Vector2(420,512), false],
        [0, Vector2(1320,512), Vector2(1984,384), true],
        [1, Vector2(420,512), Vector2(1100,384), true]
    ]
    for c in cases:
        var a = load("res://scenes/qa/monsters/boss/set1/set1boss.tscn").instantiate()
        root.add_child(a)
        if c[0] == 1: a._switch_map()
        a.leshen.global_position = c[1]
        a.leshen.facing = 1 if c[2].x > c[1].x else -1
        a.player.body.global_position = c[2]
        for i in range(20): await physics_frame
        a._set_ai(true)
        a.boss_ai.encountered = true; a.boss_ai.memory = 10.0
        a.boss_ai.last_seen = a.player.body.global_position
        a.boss_ai.thorn_cd = 99.0; a.boss_ai.claw_cd = 99.0; a.boss_ai.scream_timer = 99.0
        var jumps := 0
        var was_rising := false
        var reached := false
        for i in range(480):
            await physics_frame
            var rising: bool = a.leshen.velocity.y < -300
            if rising and not was_rising: jumps += 1
            was_rising = rising
            if c[3]:
                if a.leshen.global_position.distance_to(a.player.body.global_position) < 100:
                    reached = true
                    break
            elif absf(a.leshen.global_position.x - a.player.body.global_position.x) < 160:
                reached = true
                break
        if not reached or (not c[3] and jumps != 0) or (c[3] and jumps != 1):
            push_error("Slope traversal failed map %s %s -> %s: reached=%s jumps=%s pos=%s" % [c[0],c[1],c[2],reached,jumps,a.leshen.global_position]); quit(1); return
        a.free()
        await physics_frame
    print("Slope walks and single necessary raised-platform jumps passed on both maps")
    quit(0)
