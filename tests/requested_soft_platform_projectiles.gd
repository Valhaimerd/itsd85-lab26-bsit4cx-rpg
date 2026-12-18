extends SceneTree

var failures := 0

func check(ok: bool, message: String) -> void:
    if not ok:
        failures += 1
        push_error(message)

func _initialize() -> void:
    run.call_deferred()

func run() -> void:
    for kind in ["warrior", "fire", "frost", "archer", "rogue", "arcane"]:
        var names := {"warrior": "WarriorSkillQA", "fire": "FireMageSkillQA", "frost": "FrostMageSkillQA", "archer": "ArcherSkillQA", "rogue": "RogueSkillQA", "arcane": "ArcaneMageSkillQA"}
        var qa = load("res://tests/fixtures/class_qa/" + names[kind] + ".tscn").instantiate()
        root.add_child(qa)
        current_scene = qa
        await create_timer(0.25).timeout
        var enemy = qa.get_node("TestEnemy")
        enemy.global_position = Vector2(795, 580)
        if qa.has_node("TestEnemy2"):
            qa.get_node("TestEnemy2").collision_layer = 0
        await physics_frame
        var origin := Vector2(795, 390)
        if kind == "arcane":
            var endpoint: Vector2 = qa._beam_endpoint(origin, Vector2.DOWN, qa._beam_trace(origin, Vector2.DOWN))
            check(endpoint.y > 500.0, "Arcane Beam must pass through the soft platform")
        else:
            var script_paths := {"warrior": "warrior_test_projectile.gd", "fire": "fire_test_effect.gd", "frost": "frost_projectile.gd", "archer": "archer_test_projectile.gd", "rogue": "rogue_test_projectile.gd"}
            var shot = load("res://scripts/" + script_paths[kind]).new()
            qa.add_child(shot)
            var impacts: Array[Vector2] = []
            if kind in ["warrior", "rogue"]:
                shot.impacted.connect(func(at: Vector2): impacts.append(at))
            match kind:
                "warrior": shot.launch(qa, origin, Vector2.DOWN * 600.0, 0.5)
                "fire": shot.launch(qa, "fireball", origin, Vector2.DOWN)
                "frost": shot.launch(qa, "icicle", 0, origin, Vector2.DOWN, 0.0)
                "archer": shot.launch(qa, origin, Vector2.DOWN * 900.0, "basic")
                "rogue": shot.launch(qa, origin, Vector2.DOWN * 600.0, "sack")
            await create_timer(0.12).timeout
            if kind == "rogue":
                check(impacts.size() == 1 and absf(impacts[0].y - 432.0) < 3.0, "Shock Powder must still collide with the soft platform")
            else:
                check((is_instance_valid(shot) and shot.global_position.y > 435.0) or enemy.hits > 0, kind + " projectile must pass the soft platform")
        qa.queue_free()
        await process_frame
    print("REQUESTED_SOFT_PLATFORM_PROJECTILES failures: ", failures)
    quit(1 if failures else 0)
