extends SceneTree
func _initialize() -> void: run.call_deferred()
func run() -> void:
    var arena = load("res://scenes/qa/monsters/boss/set1/set1boss.tscn").instantiate()
    root.add_child(arena)
    arena.leshen.global_position = Vector2(300, 512)
    arena.player.body.global_position = Vector2(650, 512)
    arena.leshen.facing = 1
    arena._set_ai(true)
    arena.boss_ai.thorn_cd = 99.0
    arena.boss_ai.claw_cd = 99.0
    if not is_equal_approx(arena.leshen.sprite.sprite_frames.get_animation_speed("ground_scream"), 9.6):
        push_error("Ground scream is not 20 percent slower"); quit(1); return
    var start_x: float = arena.leshen.global_position.x
    for i in range(30): await physics_frame
    if arena.leshen.action != "ground_scream" or absf(arena.leshen.global_position.x - start_x) > 0.1:
        push_error("Encounter scream did not hold position"); quit(1); return
    var approached := false
    for i in range(120):
        await physics_frame
        if arena.leshen.global_position.x > start_x + 20.0:
            approached = true
            break
    if not approached:
        push_error("Leshen did not approach after the scream"); quit(1); return
    var ai = arena.boss_ai
    ai.set_physics_process(false)
    arena.leshen.action = ""
    ai.encounter_scream_active = false
    ai.encounter_scream_pending = false
    ai.memory = 5.0
    ai._physics_process(0.016)
    if ai.encounter_scream_pending or arena.leshen.action == "ground_scream":
        push_error("Reacquisition during memory restarted the encounter scream"); quit(1); return
    ai.memory = 0.0
    ai._physics_process(0.016)
    if arena.leshen.action != "ground_scream":
        push_error("A new encounter after memory expiry did not scream"); quit(1); return
    print("Encounter opener, pursuit, reacquisition and 9.6 FPS passed")
    arena.free()
    quit(0)
