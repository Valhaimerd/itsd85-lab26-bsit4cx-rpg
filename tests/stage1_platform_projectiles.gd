extends SceneTree

func _initialize() -> void:
    run.call_deferred()

func run() -> void:
    var paths = {"warrior": "warrior_test_projectile.gd", "archer": "archer_test_projectile.gd", "priest": "priest_penance_bolt.gd", "fire": "fire_test_effect.gd", "frost": "frost_projectile.gd"}
    for item in [[0,"warrior"],[2,"archer"],[4,"priest"],[5,"fire"],[6,"frost"],[7,"arcane"]]:
        var stage = load("res://scenes/stages/Stage1/Stage1QA.tscn").instantiate()
        root.add_child(stage)
        await process_frame
        assert(stage.activate_character(item[0]))
        var actor = stage.player
        var platform = stage.get_node("Terrain/15_10")
        var exclusions = preload("res://scripts/area_projectile_terrain.gd").one_way_exclusions(actor)
        if not platform.get_rid() in exclusions:
            printerr("FAIL ", item[1], ": Stage1 one-way platform missing from source exclusions")
            stage.free()
            quit(1)
            return
        var origin := Vector2(15 * 128 + 64, 1190)
        if item[1] == "arcane":
            var trace: Dictionary = actor._beam_trace(origin, Vector2.DOWN)
            assert(actor._beam_endpoint(origin, Vector2.DOWN, trace).y > 1300.0)
        else:
            var shot = load("res://scripts/" + paths[item[1]]).new()
            actor.add_child(shot)
            var expected_contact := Vector2.ZERO
            var contacts: Array[Vector2] = []
            match item[1]:
                "warrior": shot.launch(actor, origin, Vector2.DOWN * 900.0, 0.5)
                "archer": shot.launch(actor, origin, Vector2.DOWN * 900.0, "basic")
                "priest":
                    actor.body.global_position = origin - actor._staff_tip_offset()
                    actor._begin_cast(1)
                    actor.skill_aim[1] = Vector2.DOWN * 100.0
                    actor._update_camera_and_pointer(0.01)
                    expected_contact = actor.powder_guide.impact_position
                    assert(actor.powder_guide.impact_found and expected_contact.y > 1300.0)
                    shot.impacted.connect(func(point: Vector2, _collider: Object): contacts.append(point))
                    shot.launch(actor, actor.powder_guide.global_position, Vector2.DOWN)
                    actor.cancel_skill()
                "fire": shot.launch(actor, "fireball", origin, Vector2.DOWN)
                "frost": shot.launch(actor, "icicle", 0, origin, Vector2.DOWN, 0.0)
            var passed := false
            for frame in range(50):
                await physics_frame
                if is_instance_valid(shot) and shot.global_position.y > 1300.0:
                    passed = true
                    break
                if not is_instance_valid(shot): break
            if not passed:
                printerr("FAIL ", item[1], ": projectile did not pass Stage1 platform")
                stage.free()
                quit(1)
                return
            if item[1] == "priest":
                for frame in range(60):
                    if not is_instance_valid(shot): break
                    await physics_frame
                assert(contacts.size() == 1 and contacts[0].distance_to(expected_contact) < 1.0)
        var solid_origin := Vector2(64, 1190)
        if item[1] == "arcane":
            var trace: Dictionary = actor._beam_trace(solid_origin, Vector2.DOWN)
            var solid_endpoint: Vector2 = actor._beam_endpoint(solid_origin, Vector2.DOWN, trace)
            assert(absf(solid_endpoint.y - 1280.0) < 2.0)
        else:
            var solid_shot = load("res://scripts/" + paths[item[1]]).new()
            actor.add_child(solid_shot)
            match item[1]:
                "warrior": solid_shot.launch(actor, solid_origin, Vector2.DOWN * 900.0, 0.5)
                "archer": solid_shot.launch(actor, solid_origin, Vector2.DOWN * 900.0, "basic")
                "priest": solid_shot.launch(actor, solid_origin, Vector2.DOWN)
                "fire": solid_shot.launch(actor, "fireball", solid_origin, Vector2.DOWN)
                "frost": solid_shot.launch(actor, "icicle", 0, solid_origin, Vector2.DOWN, 0.0)
            var passed_solid := false
            for frame in range(50):
                await physics_frame
                if not is_instance_valid(solid_shot): break
                if solid_shot.global_position.y > 1290.0:
                    passed_solid = true
                    break
            assert(not passed_solid and not is_instance_valid(solid_shot))
        print("STAGE1_PLATFORM_PROJECTILE_OK ", item[1])
        stage.free()
    quit()
