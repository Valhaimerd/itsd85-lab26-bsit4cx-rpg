extends SceneTree
func _initialize() -> void: run.call_deferred()
func run() -> void:
    var arena = load("res://scenes/qa/monsters/LeshenControlArena.tscn").instantiate()
    root.add_child(arena)
    current_scene = arena
    arena._set_ai(true)
    arena.leshen.global_position = Vector2(500, 512)
    arena.player.body.global_position = Vector2(455, 512)
    for i in range(5): await physics_frame
    var ai = arena.boss_ai
    var center := Vector2(500, 384)
    for offset in [Vector2(176, 0), Vector2(-176, 0), Vector2(0, -176), Vector2(0, 176)]:
        if not ai._root_trigger_overlaps(Vector2(500, 512), Rect2(center + offset, Vector2.ZERO)):
            push_error("Root trigger excludes its circular boundary"); quit(1); return
    if ai._root_trigger_overlaps(Vector2(500, 512), Rect2(center + Vector2(177, 0), Vector2.ZERO)):
        push_error("Root trigger extends beyond its radius"); quit(1); return
    if not is_equal_approx(arena.leshen.sprite.sprite_frames.get_animation_speed("root"), 10.8):
        push_error("Root cast speed was not reduced by 10 percent"); quit(1); return
    ai.set_physics_process(false)
    var boss = arena.leshen
    var args := OS.get_cmdline_user_args()
    var tier := 2 if "pitch-black" in args else (1 if "dark" in args else 0)
    var threshold := 300 + tier * 100
    var scenario := preload("res://scripts/stages/ancient_forest/stage1_scenarios.gd").get_rules(tier)
    boss.configure_encounter(scenario.boss_health, scenario.boss_damage_percent)
    ai.phase = 1
    ai.scream_timer = 99
    ai.encountered = true
    ai.memory = 10.0
    ai.warning = 0
    ai.pending = ""
    ai.stage = ""
    ai.previous_action = ""
    ai.recovery = 0
    boss.action = ""
    ai.root_cd = 0
    ai.charge_cd = 0
    ai.claw_cd = 99.0
    ai.thorn_cd = 99.0
    boss.health = threshold + 1
    ai._physics_process(0.016)
    if ai.phase != 1: push_error("Phase 2 began above half HP"); quit(1); return
    boss.health = threshold
    boss.action = "claw"
    ai._physics_process(0.016)
    if ai.phase != 1: push_error("Phase 2 interrupted an ongoing claw"); quit(1); return
    boss.action = ""
    ai.previous_action = ""
    ai._physics_process(0.016)
    if ai.phase != 2: push_error("Phase 2 did not begin at half HP"); quit(1); return
    boss.action = ""; boss.sprite.play("idle"); ai.stage = ""; ai.previous_action = ""
    ai.claw_cd = 0.0
    ai.thorn_cd = 0.0
    ai._physics_process(0.016)
    if ai.stage != "root": push_error("Root priority failed"); quit(1); return
    boss.action = ""; boss.sprite.play("idle"); ai.stage = ""; ai.previous_action = ""
    boss.facing = 1
    arena.player.body.global_position = boss.global_position + Vector2(190, 0)
    ai._physics_process(0.016)
    if ai.stage != "root": push_error("Root should trigger outside claw range within the circle"); quit(1); return
    boss.action = ""; boss.sprite.play("idle"); ai.stage = ""; ai.previous_action = ""
    arena.player.body.global_position = boss.global_position + Vector2(230, 0)
    ai._physics_process(0.016)
    if ai.stage == "root": push_error("Root triggered outside the circle"); quit(1); return
    arena.player.body.global_position = boss.global_position + Vector2(-45, 0)
    boss.facing = -1
    boss.action = ""; boss.sprite.play("idle"); ai.stage = ""; ai.previous_action = ""; ai.root_cd = 99
    ai._physics_process(0.016)
    if ai.stage != "charge": push_error("Charge priority failed"); quit(1); return
    boss.action = ""; boss.sprite.play("idle"); ai.stage = ""; ai.previous_action = ""; ai.charge_cd = 99
    ai._physics_process(0.016)
    if ai.pending != "throw": push_error("Thorn priority failed"); quit(1); return
    ai._clear_warning(); ai.pending = ""; ai.charge_remaining = 3
    ai._physics_process(0.016)
    if ai.pending != "claw": push_error("Charge claw priority failed"); quit(1); return
    ai._clear_warning(); ai.pending = ""
    ai.charge_remaining = 0.0
    ai.previous_action = "throw"
    ai._physics_process(0.016)
    if ai.thorn_cd != 2.0 or ai.claw_cd != 1.0: push_error("Phase 2 throw cooldowns incorrect"); quit(1); return
    ai._physics_process(0.59)
    ai._physics_process(0.4)
    if not ai.pending.is_empty(): push_error("Attack began before throw cooldowns expired"); quit(1); return
    ai.charge_remaining = 3.0
    ai._physics_process(0.005)
    if not ai.pending.is_empty(): push_error("Charge bypassed claw cooldown"); quit(1); return
    ai._physics_process(0.01)
    if ai.pending != "claw": push_error("Ready claw did not begin during charge"); quit(1); return
    ai._clear_warning(); ai.pending = ""
    ai.previous_action = "claw"
    ai._physics_process(0.016)
    if ai.claw_cd != 2.0 or ai.thorn_cd != 2.0: push_error("Phase 2 charge claw cooldowns incorrect"); quit(1); return
    ai._physics_process(1.99)
    if not ai.pending.is_empty(): push_error("Charge repeated claw early"); quit(1); return
    ai._physics_process(0.02)
    if ai.pending != "claw": push_error("Charge did not repeat claw after two seconds"); quit(1); return
    ai._clear_warning(); ai.pending = ""
    ai.charge_remaining = 0.0
    ai.previous_action = "claw"
    ai.thorn_cd = 3.0
    ai._physics_process(0.016)
    if ai.claw_cd != 2.0 or ai.thorn_cd < 2.9: push_error("Claw shortened an existing longer thorn cooldown"); quit(1); return
    ai.previous_action = "throw"
    ai.claw_cd = 3.0
    ai._physics_process(0.016)
    if ai.thorn_cd < 2.9 or ai.claw_cd < 2.9: push_error("Throw shortened an existing longer cooldown"); quit(1); return
    ai.previous_action = "throw"
    ai.thorn_cd = 0.0
    ai.claw_cd = 99.0
    ai._physics_process(0.016)
    ai._physics_process(0.6)
    ai._physics_process(1.39)
    if not ai.pending.is_empty(): push_error("Thorn repeated early"); quit(1); return
    ai._physics_process(0.02)
    if ai.pending != "throw": push_error("Thorn did not repeat after two seconds"); quit(1); return
    print("LESHEN_PHASE_2_COOLDOWNS_AND_PRIORITY_OK")
    arena.queue_free()
    await create_timer(0.2).timeout
    quit(0)
