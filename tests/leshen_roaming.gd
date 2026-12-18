extends SceneTree
const PERCEPTION = preload("res://scripts/monsters/bosses/leshen/leshen_boss_perception.gd")
func _initialize() -> void: run.call_deferred()
func run() -> void:
    var origin := Vector2.ZERO
    if not PERCEPTION.overlaps(origin, 1, Rect2(Vector2(-256, 0), Vector2.ZERO)) or PERCEPTION.overlaps(origin, 1, Rect2(Vector2(-257, 0), Vector2.ZERO)):
        push_error("Rear detection radius boundary is incorrect"); quit(1); return
    if not PERCEPTION.overlaps(origin, 1, Rect2(Vector2(800, 0), Vector2(1, 1))):
        push_error("Forward detection rectangle changed"); quit(1); return
    for map in [0, 1]:
        var arena = load("res://scenes/qa/monsters/boss/set1/set1boss.tscn").instantiate()
        root.add_child(arena)
        if map == 1: arena._switch_map()
        arena.leshen.global_position = Vector2(500, 512)
        arena.player.body.global_position = Vector2(2800, 512)
        arena._set_ai(true)
        arena.boss_ai.target = null
        arena.boss_ai.roam_time = 0.0
        arena.boss_ai.idle_tick = 99.0
        var moved := false
        for i in range(120):
            await physics_frame
            if arena.boss_ai.roaming and absf(arena.leshen.ai_axis) > 0.0:
                if not is_equal_approx(absf(arena.leshen.ai_axis), 0.6):
                    push_error("Roaming axis did not use 60 percent speed"); quit(1); return
                moved = true
                break
        if not moved or arena.boss_ai.encountered or arena.boss_ai.scream_timer != 30.0:
            push_error("Map %d: no-target roaming or encounter timer failed" % map); quit(1); return
        arena.boss_ai.set_physics_process(false)
        arena.boss_ai.roam_time = 0.01
        arena.boss_ai._physics_process(0.02)
        if arena.boss_ai.roaming or arena.boss_ai.roam_time < 0.95 or arena.boss_ai.roam_time > 3.0:
            push_error("Map %d: roam timeout did not start a pause" % map); quit(1); return
        arena.boss_ai.set_physics_process(true)
        arena.boss_ai.target = arena.player
        arena.boss_ai.roaming = true
        arena.boss_ai.roam_time = 8.0
        arena.player.body.global_position = arena.leshen.global_position + Vector2(-40, 0)
        for i in range(5): await physics_frame
        if arena.boss_ai.roaming or not arena.boss_ai.encountered:
            push_error("Map %d: detection failed to interrupt roaming" % map); quit(1); return
        arena.boss_ai._clear_warning()
        arena.boss_ai.pending = ""
        arena.leshen.action = ""
        arena.player.body.global_position = Vector2(2800, 512)
        arena.boss_ai.memory = 1.0
        arena.boss_ai.roam_time = 0.0
        arena.boss_ai.last_seen = arena.leshen.global_position + Vector2(100, 0)
        await physics_frame
        await physics_frame
        if arena.boss_ai.roaming or arena.boss_ai.memory <= 0.0:
            push_error("Map %d: last-seen pursuit was interrupted by roaming" % map); quit(1); return
        arena.player.body.global_position = arena.leshen.global_position + Vector2(-40, 0)
        arena.boss_ai.idle_scream = true
        arena.leshen._start("ground_scream")
        await physics_frame
        await physics_frame
        if arena.boss_ai.idle_scream or arena.leshen.action == "ground_scream":
            push_error("Map %d: detection did not interrupt the idle scream" % map); quit(1); return
        arena.free()
        await physics_frame
    print("Leshen roaming, detection interruption and two-tile awareness passed on both maps")
    quit(0)
