extends SceneTree

func _initialize() -> void:
    run.call_deferred()

func run() -> void:
    var args := OS.get_cmdline_user_args()
    var tier := 2 if "pitch-black" in args else (1 if "dark" in args else 0)
    var stage = load("res://scenes/stages/ancient_forest/Stage1QA.tscn").instantiate()
    stage.difficulty_tier = tier
    root.add_child(stage)
    current_scene = stage
    assert(stage.activate_character(0))
    var encounter = load("res://scripts/stages/ancient_forest/stage1_encounter.gd").new()
    encounter.stage = stage
    encounter.player = stage.player
    stage.add_child(encounter)
    var started := Time.get_ticks_usec()
    encounter.set_physics_process(false)
    encounter._physics_process(12.0)
    assert(encounter.wave == 0 and encounter.panel.hp_text.text == "Preparing encounter…")
    for i in range(600):
        await physics_frame
        if not encounter.preparing_navigation: break
    print("STAGE_NAV_PROFILE tier=", tier, " preflight_ms=", (Time.get_ticks_usec() - started) / 1000.0,
        " generated=", encounter.generated_species, " species=", encounter.species_points,
        " boss=", encounter.boss_navigation_ready, " builds=", encounter.navigation_map.graph_build_count,
        " last_build_usec=", encounter.navigation_map.last_build_usec)
    assert(not encounter.preparing_navigation and encounter.generated_species.size() == [5, 7, 10][tier] and encounter.boss_navigation_ready)
    for points: Array in encounter.species_points.values(): assert(points.size() >= 2)
    assert(encounter.navigation_map.support_data_count == 1 and encounter.navigation_map.graph_build_count <= encounter.generated_species.size() + 1)
    var obstacles: Array[StaticBody2D] = []
    var first_species: int = encounter.waves[0][0]
    for index in encounter.species_points[first_species]:
        var wall := StaticBody2D.new()
        wall.collision_layer = 32
        wall.add_to_group("monster_navigation_obstacle")
        var part := CollisionShape2D.new()
        var rectangle := RectangleShape2D.new()
        rectangle.size = Vector2(80, 90)
        part.shape = rectangle
        wall.add_child(part)
        stage.add_child(wall)
        wall.global_position = encounter._spawn_position(index) - Vector2(0, 45)
        obstacles.append(wall)
    await physics_frame
    await physics_frame
    encounter.time_left = 0.0
    encounter.set_physics_process(true)
    await physics_frame
    await physics_frame
    var first_count: int = encounter.waves[0].size()
    assert(encounter.wave == 1 and encounter.undefeated.is_empty() and encounter.pending.size() == first_count,
        "Temporary obstructions must leave valid spawns pending")
    for wall in obstacles: wall.queue_free()
    for frame in range(30):
        await physics_frame
        if encounter.undefeated.size() == 1: break
    assert(encounter.wave == 1 and encounter.undefeated.size() == 1 and encounter.pending.size() == first_count - 1,
        "Wave must resume when a supported point opens")
    var actor = encounter.undefeated.values()[0]
    assert(actor.navigator.navigation == encounter.navigation_map)
    defeat(actor)
    verify_safe_previous_anchor(stage, encounter)
    stage.player.test_health = 10000.0
    encounter.wave = [6, 10, 7][tier]
    encounter._begin_wave()
    var cap := 4 + tier
    for frame in range(360):
        await physics_frame
        encounter.spawn_wait = 0.0
        if encounter.undefeated.size() == cap: break
    assert(encounter.undefeated.size() == cap and not encounter.pending.is_empty(), "Normal cap must leave part of the wave pending")
    if tier == 2:
        assert(encounter.undefeated.values().any(func(enemy): return enemy.navigator.profile.body_size.x >= 116.0), "A wide Golem must fit into the encounter")
    # Keep anchors clear here so this check isolates capacity from spawn eligibility.
    stage.player.body.global_position = Vector2(4096, 1280)
    var parked := 0
    for enemy in encounter.undefeated.values():
        enemy.global_position = Vector2(7000 + parked * 96, 1280)
        parked += 1
    var held: int = encounter.pending.size()
    for frame in range(6): await physics_frame
    assert(encounter.undefeated.size() == cap and encounter.pending.size() == held)
    defeat(encounter.undefeated.values()[0])
    for frame in range(35):
        await physics_frame
        if encounter.pending.size() < held: break
    assert(encounter.pending.size() == held - 1 and encounter.undefeated.size() == cap)
    defeat(encounter.undefeated.values()[0])
    for frame in range(30): await physics_frame
    assert(encounter.pending.size() == held - 1 and encounter.undefeated.size() == cap - 1, "Capacity reopening skipped the one-second spawn interval")
    print("STAGE_NAVIGATION_SPAWNS_OK tier=", tier)
    stage.queue_free()
    await process_frame
    quit()

func verify_safe_previous_anchor(stage: Node, encounter: Node) -> void:
    var species: int = encounter.waves[0][0]
    var candidates: Array = encounter.species_points[species]
    var near_anchor: int = candidates.front()
    var previous_anchor: int = candidates.back()
    var start: Vector2 = stage.player.body.global_position
    encounter.species_points[species] = [near_anchor, previous_anchor]
    stage.player.body.global_position = encounter._spawn_position(near_anchor)
    encounter.previous_point = previous_anchor
    encounter.pending = [species]
    encounter.spawn_wait = 0.0
    encounter._attempt_spawn()
    assert(encounter.pending.size() == 1, "An ordinary wave should keep avoiding its previous anchor")
    encounter.active_wave_time_left = 0.0
    encounter._physics_process(0.0)
    assert(encounter.pursuit_active and encounter.pending.size() == 1)
    encounter._physics_process(0.0)
    assert(encounter.pending.is_empty() and encounter.undefeated.size() == 1 and encounter.previous_point == previous_anchor,
        "Pursuit must use its previous anchor when the only alternative is too close to a player")
    defeat(encounter.undefeated.values()[0])
    encounter.species_points[species] = candidates
    stage.player.body.global_position = start

func defeat(monster: Node) -> void:
    if monster.appearance_locked:
        monster.get_parent()._finish_appearance()
    monster.receive_test_hit(10000.0)

