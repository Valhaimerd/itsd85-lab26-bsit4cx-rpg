extends SceneTree
func _initialize() -> void: run.call_deferred()
func run() -> void:
    for start_x in [1200.0, 1240.0, 1270.0]:
        var a = load("res://scenes/qa/monsters/boss/set1/set1boss.tscn").instantiate()
        root.add_child(a)
        a._switch_map()
        var profile: Dictionary = a.boss_ai.navigator.profile
        while not a.navigation_map.prepare_profile(profile): await physics_frame
        var path: Dictionary = a.navigation_map.query_static(profile, Vector2(1216, 384), Vector2(1472, 640))
        if path.status != "ready" or path.goal_position.distance_to(Vector2(1472, 640)) > 4.0:
            push_error("Map 2 raised-platform to pit graph route is missing"); quit(1); return
        a.leshen.global_position = Vector2(start_x, 384)
        a.leshen.facing = 1
        a.leshen.health = a.leshen.max_health * 0.79
        a.player.body.global_position = Vector2(1430, 640)
        for i in range(5): await physics_frame
        a._set_ai(true)
        a.boss_ai.encountered = true
        a.boss_ai.memory = 10.0
        a.boss_ai.last_seen = a.player.body.global_position
        a.boss_ai.claw_cd = 99; a.boss_ai.thorn_cd = 99; a.boss_ai.scream_timer = 99
        var reached := false
        for i in range(360):
            await physics_frame
            if a.leshen.global_position.y >= 620 and a.leshen.global_position.distance_to(a.player.body.global_position) < 160:
                reached = true
                break
        if not reached:
            push_error("Leshen failed raised-platform to pit pursuit: %s" % start_x); quit(1); return
        a.free()
        await physics_frame
    print("Map 2 raised-platform to pit pursuit passed")
    quit(0)
