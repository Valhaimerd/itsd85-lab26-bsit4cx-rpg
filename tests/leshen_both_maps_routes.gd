extends SceneTree
func _initialize() -> void: run.call_deferred()
func run() -> void:
    Engine.time_scale = 2.0
    Engine.physics_ticks_per_second = 120
    var cases = [
        [0, Vector2(500,512), Vector2(950,640)],
        [0, Vector2(950,640), Vector2(1200,512)],
        [0, Vector2(1600,384), Vector2(2050,512)],
        [0, Vector2(2050,512), Vector2(1600,384)],
        [1, Vector2(1720,512), Vector2(2280,512)],
        [1, Vector2(2280,512), Vector2(1720,512)],
        [1, Vector2(1216,384), Vector2(1430,640)],
        [1, Vector2(1450,640), Vector2(1216,384)],
        [1, Vector2(2240,384), Vector2(2800,512)],
        [1, Vector2(2800,512), Vector2(2240,384)]
    ]
    var failures: Array[String] = []
    for c in cases:
        var a = load("res://scenes/qa/monsters/boss/set1/set1boss.tscn").instantiate()
        root.add_child(a)
        if c[0] == 1: a._switch_map()
        a.leshen.global_position = c[1]
        a.leshen.facing = 1 if c[2].x > c[1].x else -1
        a.player.body.global_position = c[2]
        a.player.test_health = 1000
        for i in range(25): await physics_frame
        a._set_ai(true)
        a.boss_ai.encountered = true
        a.boss_ai.memory = 10.0
        a.boss_ai.last_seen = a.player.body.global_position
        a.boss_ai.claw_cd = 99; a.boss_ai.thorn_cd = 99; a.boss_ai.scream_timer = 99
        var closest := INF
        for i in range(480):
            await physics_frame
            closest = minf(closest, a.leshen.global_position.distance_to(a.player.body.global_position))
            if closest < 155: break
        print("map ",c[0]," start ",c[1]," target ",c[2]," actual ",a.player.body.global_position," closest ",closest," boss ",a.leshen.global_position)
        if closest >= 155:
            failures.append("map %s from %s to %s ended %s" % [c[0],c[1],c[2],a.leshen.global_position])
        a.free()
        await physics_frame
    if not failures.is_empty(): push_error("Route sweep failures: %s" % [failures]); quit(1); return
    print("Representative pursuit routes passed on both maps")
    quit(0)
