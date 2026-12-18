extends SceneTree
func _initialize() -> void: run.call_deferred()
func run() -> void:
    var a = load("res://scenes/qa/monsters/boss/set1/set1boss.tscn").instantiate()
    root.add_child(a)
    a._switch_map()
    a.leshen.global_position = Vector2(1840,512)
    a.leshen.facing = 1
    a.player.body.global_position = Vector2(1840,640)
    for i in range(30): await physics_frame
    a._set_ai(true)
    var ai = a.boss_ai
    ai.set_physics_process(false)
    ai.encountered = true
    ai.memory = 10.0
    ai.last_seen = a.player.body.global_position
    ai.thorn_cd = 99.0; ai.claw_cd = 99.0; ai.scream_timer = 99.0
    var turns := 0
    var previous: int = a.leshen.facing
    for i in range(24):
        a.player.body.global_position.x = a.leshen.global_position.x + (2.0 if i % 2 == 0 else -2.0)
        ai._physics_process(1.0 / 60.0)
        if a.leshen.facing != previous:
            turns += 1
            previous = a.leshen.facing
    if turns > 1:
        push_error("Leshen flickered facing %d times over a target directly below" % turns); quit(1); return
    a.player.body.global_position.x = a.leshen.global_position.x - 40.0
    ai._physics_process(1.0 / 60.0)
    if a.leshen.facing != -1:
        push_error("Leshen did not turn toward a clearly displaced target"); quit(1); return
    print("Stable facing over a close target and correct turn outside dead zone")
    a.free()
    quit(0)
