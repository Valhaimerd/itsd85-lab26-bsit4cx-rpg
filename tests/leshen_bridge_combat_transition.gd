extends SceneTree
func _initialize() -> void: run.call_deferred()
func run() -> void:
    var a = load("res://scenes/qa/monsters/LeshenControlArena.tscn").instantiate()
    root.add_child(a)
    a._switch_map()
    a.leshen.global_position = Vector2(1900, 512)
    a.leshen.facing = 1
    a.player.body.global_position = Vector2(1898, 640)
    a.player.test_health = 1000
    for i in range(30): await physics_frame
    a._set_ai(true)
    a.boss_ai.encountered = true
    a.boss_ai.memory = 10.0
    a.boss_ai.last_seen = a.player.body.global_position
    a.boss_ai.thorn_cd = 0.15; a.boss_ai.claw_cd = 99; a.boss_ai.scream_timer = 99
    var turns := 0
    var previous: int = a.leshen.facing
    var threw := false
    var descended := false
    for i in range(360):
        await physics_frame
        if a.leshen.facing != previous:
            turns += 1
            previous = a.leshen.facing
        if a.leshen.action == "throw": threw = true
        if a.leshen.global_position.y >= 620:
            descended = true
        if descended and threw: break
    if not threw or not descended or turns > 2:
        push_error("Bridge thorn/drop transition failed: throw=%s down=%s turns=%s pos=%s" % [threw, descended, turns, a.leshen.global_position]); quit(1); return
    print("Thorn and bridge drop completed without facing jitter")
    a.free()
    quit(0)
