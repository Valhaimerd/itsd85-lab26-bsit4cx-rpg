extends SceneTree
func _initialize() -> void: run.call_deferred()
func run() -> void:
    var arena = load("res://scenes/qa/monsters/boss/set1/set1boss.tscn").instantiate()
    root.add_child(arena)
    current_scene = arena
    for i in range(5): await physics_frame
    arena._set_ai(true)
    if not arena.ai_enabled or not arena.leshen.ai_active: push_error("AI toggle failed"); quit(1); return
    arena.leshen.global_position = Vector2(500, 512)
    arena.player.body.global_position = Vector2(455, 512)
    arena.boss_ai.thorn_cd = 99.0
    for i in range(10):
        await physics_frame
        if arena.leshen.facing != -1: push_error("Leshen faced away from target"); quit(1); return
    if arena.leshen.action != "ground_scream" or arena.leshen.ai_axis != 0.0:
        push_error("Leshen did not open the encounter with a stationary ground scream"); quit(1); return
    for i in range(90):
        await physics_frame
        if arena.leshen.action != "ground_scream": break
    await physics_frame
    if arena.boss_ai.pending != "claw" or arena.boss_ai.warning <= 0.0:
        push_error("Leshen did not prioritize the available close claw"); quit(1); return
    var last_axis := 0.0
    var reversals := 0
    for i in range(170):
        await physics_frame
        var axis: float = arena.leshen.ai_axis
        if axis != 0 and last_axis != 0 and signf(axis) != signf(last_axis): reversals += 1
        if axis != 0: last_axis = axis
    if reversals > 1: push_error("Leshen oscillated while positioning: %d" % reversals); quit(1); return
    if arena.player.test_health >= 100: push_error("Claw failed from close range"); quit(1); return
    arena.player.body.global_position = Vector2(370, 512)
    for i in range(80): await physics_frame
    if not arena.boss_ai.encountered: push_error("Encounter not detected"); quit(1); return
    if arena.player.test_health >= 100: push_error("No AI attack hit"); quit(1); return
    arena.leshen.action = ""
    arena.boss_ai.set_enabled(false)
    arena.leshen.global_position = Vector2(500, 250)
    arena.player.body.global_position = Vector2(520, 250)
    await physics_frame
    await physics_frame
    arena.leshen.velocity = Vector2(126, -100)
    arena.leshen.ai_air_axis = 0.5
    arena.boss_ai.set_enabled(true)
    await physics_frame
    await physics_frame
    if arena.leshen.is_on_floor() or arena.leshen.ai_axis < 0.0:
        push_error("Leshen reversed for attack positioning in midair"); quit(1); return
    arena.leshen.health = arena.leshen.max_health * 0.5
    for i in range(4): await physics_frame
    if arena.boss_ai.phase != 2: push_error("Phase transition failed"); quit(1); return
    arena._set_ai(false)
    if arena.leshen.ai_active: push_error("AI did not stop"); quit(1); return
    print("Leshen AI toggle, detection, hit and phase transition passed")
    arena.free()
    quit(0)
