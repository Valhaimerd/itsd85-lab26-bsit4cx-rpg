extends SceneTree
func _initialize() -> void: run.call_deferred()
func run() -> void:
    var arena = load("res://scenes/qa/monsters/boss/set1/set1boss.tscn").instantiate()
    root.add_child(arena)
    arena._set_ai(true)
    var ai = arena.boss_ai
    ai.set_physics_process(false)
    ai.target = null
    ai._warn("claw")
    var peak := 0.0
    for i in range(17):
        ai._physics_process(1.0 / 60.0)
        peak = maxf(peak, float(ai.warning_material.get_shader_parameter("strength")))
    if peak < 0.49 or ai.warning <= 0.0 or arena.leshen.action == "claw":
        push_error("Warning brightness or duration is incorrect"); quit(1); return
    for i in range(2): ai._physics_process(1.0 / 60.0)
    if ai.warning > 0.0 or arena.leshen.action != "claw" or arena.leshen.sprite.material == ai.warning_material:
        push_error("Warning did not transition to attack and restore material"); quit(1); return
    print("Brighter, faster warning and 0.3-second attack transition passed")
    arena.free()
    quit(0)
