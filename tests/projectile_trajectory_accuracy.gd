extends SceneTree

var failures := 0

func _initialize() -> void:
    run.call_deferred()

func run() -> void:
    for kind in ["warrior", "rogue"]:
        var path := "res://tests/fixtures/class_qa/WarriorSkillQA.tscn" if kind == "warrior" else "res://tests/fixtures/class_qa/RogueSkillQA.tscn"
        var scene = load(path).instantiate()
        root.add_child(scene)
        current_scene = scene
        await create_timer(0.3).timeout
        var guide = scene.trajectory_guide if kind == "warrior" else scene.powder_guide
        for scenario in [[Vector2(490, 500), Vector2(400, -100)], [Vector2(900, 500), Vector2(400, 0)]]:
            if scene.has_node("TestEnemy2"):
                scene.get_node("TestEnemy2").collision_layer = 0
            var origin: Vector2 = scenario[0]
            var velocity: Vector2 = scenario[1]
            var excluded: Array[RID] = []
            if kind == "warrior":
                excluded = preload("res://scripts/area_projectile_terrain.gd").one_way_exclusions(scene)
            guide.update_trajectory(scene.get_world_2d().direct_space_state, origin, velocity, 500.0, 2.5, 1.0 / Engine.physics_ticks_per_second, excluded)
            if not guide.impact_found:
                failures += 1
                push_error(kind + " preview did not find the expected contact")
            var expected: Vector2 = guide.impact_position
            var projectile = (load("res://scripts/warrior_test_projectile.gd") if kind == "warrior" else load("res://scripts/rogue_test_projectile.gd")).new()
            scene.add_child(projectile)
            var impacts: Array[Vector2] = []
            projectile.impacted.connect(func(at: Vector2): impacts.append(at))
            if kind == "warrior":
                projectile.launch(scene, origin, velocity, 0.5)
            else:
                projectile.launch(scene, origin, velocity, "sack")
            await create_timer(1.0).timeout
            if impacts.size() != 1 or impacts[0].distance_to(expected) > 2.0:
                failures += 1
                push_error(kind + " predicted contact must match the real projectile")
        scene.queue_free()
        await process_frame
    print("PROJECTILE_TRAJECTORY_ACCURACY failures: ", failures)
    quit(1 if failures else 0)
