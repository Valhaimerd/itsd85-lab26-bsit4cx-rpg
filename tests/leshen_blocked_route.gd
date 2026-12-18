extends SceneTree
func _initialize() -> void: run.call_deferred()
func run() -> void:
    var a = load("res://scenes/qa/monsters/boss/set1/set1boss.tscn").instantiate()
    root.add_child(a)
    current_scene = a
    a._set_ai(true)
    a.leshen.global_position = Vector2(300, 512)
    a.player.body.global_position = Vector2(550, 512)
    a._block(Vector2(425, 472), Vector2(32, 80))
    a.boss_ai.encountered = true
    a.boss_ai.last_seen = Vector2(550, 512)
    a.boss_ai.memory = 10.0
    a.boss_ai.claw_cd = 99
    a.boss_ai.thorn_cd = 99
    a.boss_ai.scream_timer = 99
    var min_y := 512.0
    var max_x := 300.0
    for i in range(200):
        await physics_frame
        min_y = minf(min_y, a.leshen.global_position.y)
        max_x = maxf(max_x, a.leshen.global_position.x)
    if min_y > 430 or max_x < 450:
        push_error("Blocked route recovery failed: min_y=%s max_x=%s" % [min_y, max_x])
        quit(1)
        return
    print("Leshen blocked-route jump passed: ", min_y, ", ", max_x)
    a.queue_free()
    await create_timer(0.2).timeout
    quit(0)
