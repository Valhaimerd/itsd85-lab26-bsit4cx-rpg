extends SceneTree
func _initialize() -> void: run.call_deferred()
func run() -> void:
    var arena = load("res://scenes/qa/monsters/boss/set1/set1boss.tscn").instantiate()
    root.add_child(arena)
    current_scene = arena
    arena._set_ai(true)
    arena.leshen.global_position = Vector2(300, 512)
    arena.player.body.global_position = Vector2(600, 512)
    for i in range(5): await physics_frame
    var ai = arena.boss_ai
    ai.set_physics_process(false)
    arena.leshen.ai_axis = 0
    arena.leshen.ai_jump = false
    ai.route.clear()
    ai.route.append({"position": Vector2(100, 512), "kind": "jump"})
    ai.progress_time = 0.69
    ai.progress_origin = arena.leshen.global_position
    ai._pursue(arena.player.body.global_position, 0.05, true)
    if arena.leshen.ai_axis <= 0 or not arena.leshen.ai_charge or arena.leshen.ai_jump:
        push_error("Charge followed stale waypoint or jumped without obstacle"); quit(1); return
    print("Charge follows target despite stale reverse waypoint and stall timer")
    arena.queue_free()
    await create_timer(0.2).timeout
    quit(0)
