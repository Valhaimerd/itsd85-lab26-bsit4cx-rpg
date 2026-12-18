extends SceneTree

const SCENARIOS := preload("res://scripts/stages/ancient_forest/stage1_scenarios.gd")

func _initialize() -> void:
    run.call_deferred()

func check(condition: bool, message: String) -> bool:
    if not condition:
        push_error(message)
        quit(1)
        return false
    return true

func check_wall_cooldown_across_control(arena: Node) -> bool:
    var mage = arena.player
    if not check(mage._place_wall(arena.player_spawn + Vector2(-128.0, 0.0)), "Could not place the arena test wall"): return false
    mage.wall_window = 0.001
    mage.walls[0].remaining = 0.2
    arena.select_actor(2)
    for frame in range(5): await physics_frame
    if not check(mage.wall_cast_active and not mage.walls.is_empty() and is_zero_approx(mage.skill_cooldowns[3]),
        "Wall of Flames must stay active until the wall ends while controlling Leshen"): return false
    for frame in range(19): await physics_frame
    var remaining: float = mage.skill_cooldowns[3]
    if not check(not mage.wall_cast_active and mage.walls.is_empty() and remaining > 11.6 and remaining < 11.9,
        "Wall of Flames cooldown must tick after expiry while controlling Leshen (%.2fs left)" % remaining): return false
    arena.select_actor(1)
    for frame in range(3): await physics_frame
    return check(mage.skill_cooldowns[3] < remaining and not mage._eligible(3),
        "Returning to Fire Mage must continue the existing wall cooldown")

func run() -> void:
    var arena = load("res://scenes/qa/monsters/boss/set1/set1boss.tscn").instantiate()
    root.add_child(arena)
    current_scene = arena
    for i in range(5): await physics_frame
    if not check(is_instance_valid(arena.player) and is_instance_valid(arena.leshen), "Both actors must exist"): return
    if not check(get_nodes_in_group("rogue_test_enemies").size() == 1, "Only Leshen should be an active enemy"): return
    if not check(not arena.player.has_node("TestEnemy") and not arena.player.has_node("TestEnemy2"), "Dummy nodes remain in the arena"): return
    if not check(arena.selected_actor == 1 and arena.player.arena_controlled, "Initial selection failed"): return
    if not check(arena.scenario_tier == SCENARIOS.Tier.DIM and arena.leshen.health == 600.0 and not arena.ai_enabled,
        "Arena must start with Dim balance and wait for the AI control"): return
    var args := OS.get_cmdline_user_args()
    var tier := 2 if "pitch-black" in args else (1 if "dark" in args else 0)
    var cycle := InputEventKey.new()
    cycle.pressed = true
    cycle.physical_keycode = KEY_5
    for step in range(1, SCENARIOS.TIER_NAMES.size() + tier + 1):
        arena._input(cycle)
        await process_frame
        var expected_tier := step % SCENARIOS.TIER_NAMES.size()
        var expected := SCENARIOS.get_rules(expected_tier)
        if not check(arena.scenario_tier == expected_tier and arena.leshen.health == expected.boss_health
            and arena.leshen.claw_damage == SCENARIOS.scale_boss_damage(14, expected.boss_damage_percent)
            and arena.leshen.thorn_damage == SCENARIOS.scale_boss_damage(10, expected.boss_damage_percent)
            and arena.leshen.root_damage == SCENARIOS.scale_boss_damage(20, expected.boss_damage_percent),
            "Scenario control did not respawn Leshen with Stage 1 balance"): return
    if not await check_wall_cooldown_across_control(arena): return
    arena.select_actor(2)
    await physics_frame
    if not check(arena.selected_actor == 2 and arena.leshen.controlled and not arena.player.arena_controlled, "Leshen selection failed"): return
    var boss = arena.leshen
    if not check(boss.SPEED == 250.0, "Boss base speed changed"): return
    var maximum: int = SCENARIOS.get_rules(tier).boss_health
    var hits: Array = [[14, 10, 20], [17, 12, 24], [20, 14, 28]][tier]
    arena._toggle_leshen_health()
    if not check(boss.health == maximum * 0.5, "Half-health toggle failed"): return
    arena._toggle_leshen_health()
    if not check(boss.health == maximum, "Full-health toggle failed"): return
    if not check(boss.collision_layer == 0 and boss.damage_area.collision_layer == 4 and boss.damage_area.get_child_count() == 4, "Separate damage area missing"): return
    var clean_bounds: Rect2 = boss.get_damage_bounds()
    var arrow_embed := AnimatedSprite2D.new()
    boss.damage_area.add_child(arrow_embed)
    if not check(boss.get_damage_bounds() == clean_bounds, "Embedded arrow changed the damage bounds"): return
    var initial_facing: int = boss.facing
    boss.facing *= -1
    boss._update_damage_area()
    var mirrored_bounds: Rect2 = boss.get_damage_bounds()
    if not check(is_equal_approx(mirrored_bounds.get_center().x + clean_bounds.get_center().x, boss.global_position.x * 2) and mirrored_bounds.size == clean_bounds.size, "Embedded arrow blocked hurtbox mirroring"): return
    boss.facing = initial_facing
    boss._update_damage_area()
    arrow_embed.free()
    for animation in boss.sprite.sprite_frames.get_animation_names():
        var expected := (6.67 if animation == &"idle" else 15.0) * 0.8
        if animation == &"walk": expected *= 0.8
        if animation == &"charge": expected *= 0.7
        if animation == &"root": expected *= 0.9
        if animation == &"ground_scream": expected *= 0.8
        if not check(is_equal_approx(boss.sprite.sprite_frames.get_animation_speed(animation), expected), "Incorrect animation speed: %s" % animation): return
    var before: float = boss.health
    arena.player._combat_hit(boss, 10.0)
    if not check(boss.health < before, "Fire Mage damage failed"): return
    boss.receive_ongoing_test_damage(2.0)
    if not check(boss.health < before - 10.0, "Ongoing damage failed"): return
    boss.global_position = Vector2(300, 512)
    arena.player.body.global_position = Vector2(200, 512)
    boss.facing = -1
    var mage_hp: float = arena.player.test_health
    boss._start("claw")
    boss.sprite.frame = 4
    await process_frame
    if not check(arena.player.test_health == mage_hp - hits[0], "Claw hit failed"): return
    if not check(is_equal_approx(arena.player.get_node("TrollKnockback").distance, 64.0) and arena.player.get_node("TrollKnockback").remaining > 0.0, "Claw knockback failed"): return
    boss._on_frame()
    if not check(arena.player.test_health == mage_hp - hits[0], "Claw hit duplicated"): return
    while arena.player.get_node("TrollKnockback").remaining > 0.0: await physics_frame
    arena.player.body.global_position = Vector2(200, 512)
    boss.action = ""
    arena.player.untargetable_left = 1.0
    boss._start("throw")
    boss.sprite.frame = 4
    var unaimed = get_first_node_in_group("leshen_arena_projectiles")
    if not check(is_instance_valid(unaimed) and unaimed.target == null,
        "Manual thorn must use the same target eligibility as Stage 1"): return
    unaimed.free()
    arena.player.untargetable_left = 0.0
    boss.action = ""
    boss._start("throw")
    if not check(is_equal_approx(boss.sprite.scale.x, 1.8), "Throw registration not applied"): return
    boss.sprite.frame = 4
    arena.select_actor(1)
    await create_timer(0.3).timeout
    if not check(arena.player.test_health == mage_hp - hits[0] - hits[1], "Branch failed to hit after switching control"): return
    if not check(arena.player.get_node("MossRoot").remaining > 0.0 and arena.player.get_node("MossRoot").remaining <= 1.0, "Branch root duration failed"): return
    arena.player.get_node("MossRoot").clear_root()
    arena.player.get_node("MossRoot").immunity = 0.0
    arena.select_actor(2)
    boss.action = ""
    boss.global_position = Vector2(303, 512)
    var terrain_count: int = arena.terrain.get_child_count()
    arena._block(Vector2(271, 128.5), Vector2(50, 1), true)
    arena._block(Vector2(271, 260.5), Vector2(50, 1), true)
    arena._block(Vector2(271, 380.5), Vector2(50, 1), true)
    await physics_frame
    await physics_frame
    var pit_surfaces: Array[Vector2] = boss._root_surface_points(Vector2(1024, 511.925))
    var found_pit_floor := false
    var found_bridge := false
    for point in pit_surfaces:
        if absf(point.x - 800.0) < 0.1 and absf(point.y - 640.0) < 0.1: found_pit_floor = true
        if absf(point.x - 800.0) < 0.1 and absf(point.y - 512.0) < 0.1: found_bridge = true
    var edge_surfaces: Array[Vector2] = boss._root_surface_points(Vector2(1040, 511.925))
    for point in edge_surfaces:
        if not check(not (absf(point.x - 1008.0) < 0.1 and absf(point.y - 640.0) < 0.1), "Root footprint overlaps solid pit wall"): return
    if not check(found_pit_floor and found_bridge, "Pit floor and bridge not both found at physics-margin height"): return
    var surfaces: Array[Vector2] = boss._root_surface_points(boss.global_position)
    var found_limit := false
    var found_upper := false
    var found_lower := false
    for point in surfaces:
        if absf(point.x - 271.0) < 0.1 and absf(point.y - 128.0) < 2.0: found_limit = true
        if absf(point.x - 271.0) < 0.1 and absf(point.y - 260.0) < 2.0: found_upper = true
        if absf(point.x - 271.0) < 0.1 and absf(point.y - 380.0) < 2.0: found_lower = true
        if not check(absf(point.x - 303.0) <= 320.0 and point.y >= 128.0 and point.y <= 640.0, "Root outside cast area"): return
    if not check(found_limit and found_upper and found_lower, "Stacked platforms or upper boundary not detected"): return
    arena.terrain.get_child(terrain_count + 2).free()
    arena.terrain.get_child(terrain_count + 1).free()
    arena.terrain.get_child(terrain_count).free()
    boss.global_position = Vector2(300, 512)
    var before_roots: float = arena.player.test_health
    var root_status = arena.player.get_node("MossRoot")
    arena.player.body.global_position = Vector2(200, 400)
    arena.player.set_physics_process(false)
    var cast := InputEventKey.new()
    cast.pressed = true
    cast.physical_keycode = KEY_L
    boss._input(cast)
    if not check(boss.action == "root" and is_equal_approx(boss.sprite.scale.x, 1.87), "Root cast input or registration failed"): return
    boss.sprite.frame = 6
    if not check(not boss.sprite.is_playing() and boss.root_points.size() > 0, "Root cast did not hold and warn"): return
    await create_timer(1.05).timeout
    if not check(arena.player.test_health == before_roots and root_status.remaining == 0.0,
        "Airborne Mage above all visible spikes must avoid damage and root"): return
    # Land between adjacent clusters during the eruption; both bases reach the collider.
    arena.player.body.global_position = Vector2(300, 512)
    await create_timer(0.12).timeout
    if not check(arena.player.test_health == before_roots - hits[2], "Landing on the spikes must deal one hit"): return
    if not check(root_status.remaining > 1.7 and root_status.remaining <= 2.0, "Eruption root duration failed"): return
    await create_timer(0.83).timeout
    if not check(arena.player.test_health == before_roots - hits[2] and boss.sprite.is_playing(),
        "Overlapping spikes must not repeat damage before recovery"): return
    boss.action = ""
    boss.ai_active = true
    root_status.clear_root()
    root_status.immunity = 0.0
    arena.player.body.global_position = Vector2(332, 475)
    boss._start("root")
    boss.sprite.frame = 6
    await create_timer(1.05).timeout
    if not check(arena.player.test_health == before_roots - 2 * hits[2],
        "A jumping player who touches a rising spike must take exactly one hit"): return
    arena.player.set_physics_process(true)
    boss.ai_active = false
    boss.action = ""
    boss.sprite.play("idle")
    if not check(is_equal_approx(boss.sprite.scale.x, 2.0) and is_equal_approx(boss.sprite.position.y, -162.0), "Idle registration not restored"): return
    boss.sprite.play("charge")
    if not check(is_equal_approx(boss.sprite.scale.x, 1.615), "Charge registration not applied"): return
    boss.sprite.play("idle")
    boss.global_position = Vector2(300, 512)
    boss.velocity = Vector2.ZERO
    for i in range(4): await physics_frame
    var start_y: float = boss.global_position.y
    Input.action_press("qa_jump")
    await physics_frame
    await physics_frame
    Input.action_release("qa_jump")
    var min_y := start_y
    var saw_jump_last_frame := false
    var saw_fall := false
    var fall_started_after_jump := false
    for i in range(75):
        await physics_frame
        min_y = minf(min_y, boss.global_position.y)
        if boss.sprite.animation == "jump" and boss.sprite.frame == 7:
            saw_jump_last_frame = true
        if boss.sprite.animation == "fall":
            saw_fall = true
            fall_started_after_jump = saw_jump_last_frame
    if not check(saw_jump_last_frame and saw_fall and fall_started_after_jump, "Jump-to-fall sequence failed"): return
    if not check(boss.is_on_floor() and boss.sprite.animation == "idle", "Landing did not cancel fall"): return
    var height := start_y - min_y
    if not check(height > 260 and height < 295, "Jump apex outside tolerance: %s" % height): return
    Input.action_press("qa_attack")
    arena.select_actor(1)
    await physics_frame
    await physics_frame
    if not check(not arena.player.arena_input_armed, "Held attack was not blocked after switching"): return
    Input.action_release("qa_attack")
    await physics_frame
    if not check(arena.player.arena_controlled and not boss.controlled, "Mage reselection failed"): return
    arena._switch_map()
    for i in range(4): await physics_frame
    if not check(arena.active_map == 1 and arena.selected_actor == 1 and is_instance_valid(arena.leshen), "Map switch failed"): return
    arena.select_actor(2)
    await physics_frame
    var start_x: float = arena.leshen.global_position.x
    Input.action_press("qa_right")
    for i in range(12): await physics_frame
    Input.action_release("qa_right")
    if not check(arena.leshen.global_position.x > start_x, "Leshen cannot move on map 2"): return
    arena._reset_actors()
    await process_frame
    if not check(arena.selected_actor == 2 and arena.leshen.health == maximum and arena.leshen.controlled, "Reset failed"): return
    boss = arena.leshen
    boss.global_position = Vector2(300, 512)
    await physics_frame
    var scream_start: float = boss.global_position.y
    boss._start("scream_rise")
    await create_timer(1.0).timeout
    var lift: float = scream_start - boss.global_position.y
    if not check(boss.action == "scream_loop" and absf(lift - 128.0) < 8.0, "Scream lift incorrect: %s" % lift): return
    await create_timer(0.45).timeout
    var debris_count := 0
    for child in boss.get_children():
        if child.has_meta("scream_debris"): debris_count += 1
    if not check(debris_count == 9, "Expected nine staggered scream debris bursts, got %d" % debris_count): return
    await create_timer(1.05).timeout
    if not check(boss.action == "scream_descent", "Scream did not descend automatically"): return
    for i in range(70):
        await physics_frame
        if boss.sprite.frame == 7: break
    await physics_frame
    if not check(boss.sprite.animation == "scream_descent" and boss.sprite.frame == 7, "Descent final pose was not reached"): return
    var feet_y: float = boss.global_position.y + boss.sprite.position.y + (214.0 - 124.0) * boss.sprite.scale.y
    if not check(absf(feet_y - scream_start) < 3.0, "Descent final feet above ground: %s" % (feet_y - scream_start)): return
    await create_timer(0.3).timeout
    if not check(absf(boss.global_position.y - scream_start) < 3.0, "Scream did not return to starting height"): return
    boss.action = ""
    boss.sprite.play("jump")
    if not check(is_equal_approx(boss.sprite.scale.x, 1.92), "Jump registration failed"): return
    boss.sprite.play("fall")
    if not check(is_equal_approx(boss.sprite.scale.x, 1.8), "Fall registration failed"): return
    if not check(is_equal_approx(boss.sprite.position.y, -168.075) and is_equal_approx(boss.sprite.position.x, -12.0 * boss.facing), "Fall entry offset failed"): return
    boss.sprite.frame = 7
    if not check(is_equal_approx(boss.sprite.position.y, -196.2), "Fall ground offset failed"): return
    boss.sprite.play("idle")
    if not check(is_equal_approx(boss.sprite.position.y, -162.0), "Fall to idle registration failed"): return
    boss.sprite.play("walk")
    if not check(is_equal_approx(boss.sprite.scale.x, 1.92), "Walk registration failed"): return
    var entrance_key := InputEventKey.new()
    entrance_key.pressed = true
    entrance_key.physical_keycode = KEY_B
    boss._input(entrance_key)
    if not check(is_equal_approx(boss.sprite.scale.x, 1.7), "Awaken registration failed"): return
    if not check(boss.appearance_locked and boss.damage_area.collision_layer == 0
        and not boss.receive_test_hit(10.0), "Manual entrance must share the Stage 1 damage gate"): return
    boss._on_finished()
    if not check(boss.action == "rise" and is_equal_approx(boss.sprite.scale.x, 1.7), "Entrance did not advance to rise"): return
    boss._on_finished()
    if not check(boss.action == "settle" and is_equal_approx(boss.sprite.scale.x, 1.7), "Entrance did not advance to settle"): return
    boss._on_finished()
    if not check(boss.action == "" and not boss.appearance_locked and boss.damage_area.collision_layer == 4,
        "Settle must restore Leshen's combat hurtbox"): return
    boss._start("scream_rise")
    boss._on_finished()
    if not check(boss.action == "scream_loop" and is_equal_approx(boss.sprite.scale.x, 1.9) and boss.sprite.material == null and is_equal_approx(boss.sprite.position.x, (-28.0 * 0.95 - 15.4) * boss.facing), "Scream loop registration failed"): return
    boss.set_arena_controlled(false)
    if not check(boss.action == "scream_loop", "Switch interrupted scream"): return
    boss._start("scream_descent")
    if not check(boss.action == "scream_descent" and is_equal_approx(boss.sprite.scale.x, 1.8) and boss.sprite.material == boss.descent_edge_filter, "Scream descent registration failed"): return
    boss.sprite.frame = 7
    if not check(is_equal_approx(boss.sprite.position.x, -15.4 * boss.facing) and is_equal_approx(boss.sprite.position.y, -162.0), "Scream descent endpoint registration failed"): return
    boss.action = ""
    boss._start("ground_scream")
    boss.sprite.frame = 7
    if not check(is_equal_approx(boss.sprite.position.x, 22.0 * boss.facing) and is_equal_approx(boss.sprite.position.y, -164.0), "Grounded scream end alignment failed"): return
    boss._on_finished()
    if not check(boss.action == "" and boss.sprite.animation == "idle" and is_equal_approx(boss.sprite.position.x, 0.0), "Grounded scream recovery failed"): return
    boss._defeat()
    if not check(not boss.alive and boss.action == "death_scream", "Defeat scream failed"): return
    boss._on_finished()
    if not check(boss.action == "death", "Defeat collapse failed"): return
    boss.sprite.frame = 7
    if not check(is_equal_approx(boss.sprite.position.y, -136.0), "Death final ground registration failed"): return
    print("LESHEN_ARENA_TIER_%d_OK; measured jump apex %.1f scene units" % [tier, height])
    arena.queue_free()
    await create_timer(0.2).timeout
    quit(0)
