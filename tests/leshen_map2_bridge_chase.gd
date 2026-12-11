extends SceneTree
func _initialize() -> void: run.call_deferred()
func run() -> void:
    var a = load("res://scenes/qa/monsters/LeshenControlArena.tscn").instantiate()
    root.add_child(a)
    a._switch_map()
    a.leshen.global_position = Vector2(1720, 512)
    a.leshen.facing = -1
    a.player.body.global_position = Vector2(2280, 512)
    for i in range(5): await physics_frame
    a._set_ai(true)
    a.boss_ai.encountered = true
    a.boss_ai.last_seen = a.player.body.global_position
    a.boss_ai.memory = 10.0
    a.boss_ai.claw_cd = 99.0; a.boss_ai.thorn_cd = 99.0; a.boss_ai.scream_timer = 99.0
    for i in range(3): await physics_frame
    if a.leshen.facing != 1 or a.leshen.ai_axis <= 0.0:
        push_error("Leshen did not face and pursue the remembered target"); quit(1); return
    var reached := false
    for i in range(240):
        await physics_frame
        if a.leshen.global_position.distance_to(a.player.body.global_position) < 160:
            reached = true
            break
    if not reached:
        push_error("Leshen could not pursue through the map 2 bridge-and-ledge area: %s" % a.leshen.global_position); quit(1); return
    print("Leshen faced and pursued across the map 2 bridge-and-ledge area")
    a.free()
    quit(0)
