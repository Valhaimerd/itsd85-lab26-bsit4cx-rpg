extends SceneTree

var failures := 0

func check(ok: bool, message: String) -> void:
    if not ok:
        failures += 1
        push_error(message)

func _initialize() -> void:
    run.call_deferred()

func run() -> void:
    var qa = load("res://tests/fixtures/class_qa/FrostMageSkillQA.tscn").instantiate()
    root.add_child(qa)
    current_scene = qa
    await create_timer(0.3).timeout
    var enemies := [qa.get_node("TestEnemy"), qa.get_node("TestEnemy2")]
    for i in range(2):
        var enemy = preload("res://scripts/rogue_test_enemy.gd").new()
        enemy.collision_layer = 4
        enemy.collision_mask = 0
        qa.add_child(enemy)
        enemy.attach_qa(qa)
        enemies.append(enemy)
    for i in range(4):
        enemies[i].global_position = Vector2(1350 + i * 90, 560)
    await physics_frame
    var lance = preload("res://scripts/frost_projectile.gd").new()
    qa.add_child(lance)
    lance.launch(qa, "lance", Vector2(1250, 520), Vector2.RIGHT, 0.0)
    await create_timer(0.7).timeout
    check(enemies[0].hits == 1 and enemies[1].hits == 1 and enemies[2].hits == 1 and enemies[3].hits == 0, "Lance must hit three distinct enemies and stop before the fourth")
    check(qa.delayed_freezes.size() == 3, "Lance must schedule one freeze for each hit")
    qa.delayed_freezes.clear()
    qa._start_storm(Vector2(1700, 560))
    var storm: Dictionary = qa.storms.back()
    check(is_equal_approx(storm.left, 18.0), "Blizzard must last 18 seconds")
    check(qa.has_method("_storm_area"), "Blizzard must expose its rectangular gameplay area")
    check(qa.has_method("_blizzard_shard_hit"), "Blizzard damage must be delivered by shard hits")
    var area: Rect2 = qa._storm_area(Vector2(1700, 560))
    check(area == Rect2(1540, 400, 320, 160), "Blizzard box must match planned dimensions and selected floor")
    qa.set_physics_process(false)
    enemies[0].global_position = Vector2(1700, 555)
    enemies[1].global_position = Vector2(1770, 555)
    var platform := StaticBody2D.new()
    platform.position = Vector2(1700, 440)
    var platform_shape := CollisionShape2D.new()
    platform_shape.shape = RectangleShape2D.new()
    platform_shape.shape.size = Vector2(50, 12)
    platform_shape.one_way_collision = true
    platform.add_child(platform_shape)
    qa.add_child(platform)
    var wall := StaticBody2D.new()
    wall.position = Vector2(1770, 465)
    var wall_shape := CollisionShape2D.new()
    wall_shape.shape = RectangleShape2D.new()
    wall_shape.shape.size = Vector2(40, 80)
    wall.add_child(wall_shape)
    qa.add_child(wall)
    await physics_frame
    var before_hit: int = enemies[0].hits
    var before_miss: int = enemies[1].hits
    var shard = preload("res://scripts/frost_projectile.gd").new()
    qa.add_child(shard)
    shard.launch_shard(qa, Vector2(1700, 380), area, storm, 1)
    await create_timer(0.4).timeout
    check(enemies[0].hits == before_hit + 1, "A Blizzard shard must damage an enemy it contacts")
    check(enemies[1].hits == before_miss, "A Blizzard shard must not damage an unhit enemy in its box")
    var frost: Dictionary = qa.frost_states[enemies[0].get_instance_id()]
    check(frost.chill > 0.0 and frost.freeze == 0.0, "Blizzard applies chill without the former mini-freeze")
    var blocked = preload("res://scripts/frost_projectile.gd").new()
    qa.add_child(blocked)
    blocked.launch_shard(qa, Vector2(1770, 380), area, storm, 2)
    await create_timer(0.4).timeout
    check(enemies[1].hits == before_miss and not is_instance_valid(blocked), "A solid wall inside the box must stop the shard before the enemy")
    storm.emit = 0.0
    storm.pending_shards.clear()
    var count_before: int = qa.get_child_count()
    qa._advance_storms(0.0)
    check(qa.get_child_count() == count_before + 1, "First Blizzard shard spawns immediately")
    qa._advance_storms(0.09)
    check(qa.get_child_count() == count_before + 1, "Second shard waits for its offset")
    qa._advance_storms(0.02)
    check(qa.get_child_count() == count_before + 2, "Second shard spawns after 0.1 seconds")
    check(storm.emit >= 0.09 and storm.emit <= 0.19, "Next Blizzard interval lies between 0.20 and 0.30 seconds")
    qa._advance_storms(21.0)
    check(qa.storms.is_empty() and not storm.active, "Blizzard expiry stops emission and removes the storm")
    qa.queue_free()
    await process_frame
    var archer = load("res://tests/fixtures/class_qa/ArcherSkillQA.tscn").instantiate()
    root.add_child(archer)
    current_scene = archer
    await create_timer(0.2).timeout
    var archer_enemy = archer.get_node("TestEnemy")
    archer_enemy.global_position = Vector2(1450, 555)
    var archer_wall := StaticBody2D.new()
    archer_wall.position = Vector2(1450, 465)
    var archer_wall_shape := CollisionShape2D.new()
    archer_wall_shape.shape = RectangleShape2D.new()
    archer_wall_shape.shape.size = Vector2(40, 80)
    archer_wall.add_child(archer_wall_shape)
    archer.add_child(archer_wall)
    await physics_frame
    var arrow = preload("res://scripts/archer_test_projectile.gd").new()
    archer.add_child(arrow)
    arrow.configure_rain(Vector2(1450, 560), archer.RAIN_RADIUS, archer.get_node("Floor"))
    arrow.launch(archer, Vector2(1450, 380), Vector2(0, 900), "rain")
    await create_timer(0.3).timeout
    check(archer_enemy.hits == 1 and not is_instance_valid(arrow), "Rain must pass overhead hard terrain and hit the enemy on the selected floor")
    var outside = preload("res://scripts/archer_test_projectile.gd").new()
    archer.add_child(outside)
    archer_enemy.global_position = Vector2(1560, 466)
    outside.configure_rain(Vector2(1450, 560), archer.RAIN_RADIUS, archer.get_node("Floor"))
    outside.launch(archer, Vector2(1560, 350), Vector2(0, 900), "rain")
    await create_timer(0.25).timeout
    check(archer_enemy.hits == 1, "Rain must ignore an enemy outside the circle but within the former rectangle")
    archer.queue_free()
    await process_frame
    print("FROST_ARCHER_AREA_REVISION failures: ", failures)
    quit(1 if failures else 0)
