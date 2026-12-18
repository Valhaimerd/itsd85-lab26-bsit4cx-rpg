extends SceneTree
func _initialize() -> void: run.call_deferred()
func run() -> void:
    var arena = load("res://scenes/qa/monsters/boss/set1/set1boss.tscn").instantiate()
    root.add_child(arena)
    arena.leshen.global_position = Vector2(1320,512)
    for i in range(5): await physics_frame
    arena._set_ai(true)
    var ai = arena.boss_ai
    ai.set_physics_process(false)
    ai.routes = null
    ai.route_timer = 10.0
    ai.route.clear()
    ai.route.append({"position": arena.leshen.global_position + Vector2(200,-128), "kind":"jump"})
    arena.leshen.ai_jump = false
    ai._pursue(arena.leshen.global_position + Vector2(400,-128), 1.0 / 60.0, false, true)
    if arena.leshen.ai_jump or arena.leshen.ai_axis <= 0.0:
        push_error("Leshen jumped before approaching a distant jump waypoint"); quit(1); return
    ai.route.clear()
    ai.route.append({"position": arena.leshen.global_position + Vector2(45,-128), "kind":"jump"})
    arena.leshen.ai_jump = false
    ai._pursue(arena.leshen.global_position + Vector2(400,-128), 1.0 / 60.0, false, true)
    if not arena.leshen.ai_jump:
        push_error("Leshen did not jump after reaching the waypoint"); quit(1); return
    print("Leshen approaches a jump waypoint before jumping")
    arena.free()
    quit(0)
