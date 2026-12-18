extends SceneTree

func _initialize() -> void:
    run.call_deferred()

func run() -> void:
    for pair in [[0,"berserk_pulse"],[1,"powder_burst"],[2,"power_flight"],[3,"purge_glow"],[3,"oath_pulse"],[4,"penance_bolt_flight"],[5,"fireball_flight"],[6,"icicle_flight"],[7,"missiles_missile_flight"]]:
        var stage = load("res://scenes/stages/Stage1/Stage1QA.tscn").instantiate()
        root.add_child(stage)
        await process_frame
        assert(stage.activate_character(pair[0]))
        var fx = stage.player._make_effect(pair[1])
        fx.position = stage.player.body.position + Vector2(120, -40)
        stage.player.add_child(fx)
        await create_timer(0.3).timeout
        var group = "terrain_impact_lights" if pair[1] == "powder_burst" else "terrain_skill_lights"
        var lights = get_nodes_in_group(group)
        assert(lights.size() == 1)
        var light = lights[0]
        assert(light.energy > 0.0 and light.global_position.distance_to(fx.global_position) < 1.0)
        if pair[0] == 3:
            assert(is_equal_approx(light.texture_scale * 64.0, 12.0) and light.color == Color("e5ecff"),
                "The silvery formation light must fit around the mace head")
        fx.queue_free()
        await create_timer(0.5).timeout
        assert(get_nodes_in_group(group).is_empty())
        stage.free()
        print("STAGE1_SKILL_LIGHT_OK ", pair[1])
    quit()
