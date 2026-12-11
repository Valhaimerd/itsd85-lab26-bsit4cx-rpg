extends SceneTree

func _initialize() -> void:
    run.call_deferred()

func run() -> void:
    for path in ["res://scenes/qa/characters/ClassTerrainQA.tscn", "res://scenes/qa/characters/ClassSkillQA.tscn"]:
        var arena = load(path).instantiate()
        arena.initial_class = 0
        root.add_child(arena)
        await process_frame
        arena.switch_class(5)
        var qa = arena.active
        var enemy = qa.get_node("TestEnemy")
        qa._fire_hit(enemy, 1.0, true)
        await create_timer(0.25).timeout
        var lights = get_nodes_in_group("burning_status_lights")
        assert(lights.size() == 1)
        var light = lights[0]
        var emitter = qa.fire_status[enemy.get_instance_id()].fx
        assert(light.source.get_ref() == emitter and light.energy > 0.0)
        qa._fire_hit(enemy, 1.0, true)
        await create_timer(0.2).timeout
        assert(get_nodes_in_group("burning_status_lights").size() == 1)
        enemy.global_position.x += 60.0
        await create_timer(0.1).timeout
        assert(light.global_position.distance_to(emitter.global_position + Vector2(0, -40)) < 2.0)
        qa.fire_status[enemy.get_instance_id()].burn_left = 0.01
        qa._advance_fire_status(0.02)
        await create_timer(0.05).timeout
        assert(light.ending)
        await create_timer(0.4).timeout
        assert(get_nodes_in_group("burning_status_lights").is_empty())
        arena.queue_free()
        await process_frame
    print("BURNING_LIGHT_QA_OK")
    quit()
