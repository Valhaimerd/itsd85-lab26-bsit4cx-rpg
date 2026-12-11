extends SceneTree

func _initialize() -> void:
    call_deferred("run_test")

func run_test() -> void:
    var terrain = load("res://scenes/qa/characters/ClassTerrainQA.tscn").instantiate()
    terrain.initial_class = 0
    root.add_child(terrain)
    await physics_frame
    var reference = terrain.active
    var polygons: Array = []
    for n in range(2):
        polygons.append(reference.get_node("TerrainVisuals").get_child(n).polygon)
    var bridge_position: Vector2 = reference.get_node("SoftPlatform").position
    var boundaries := {}
    for side in ["LeftBoundary", "RightBoundary"]:
        boundaries[side] = reference.get_node(side).position
    terrain.free()
    var skills = load("res://scenes/qa/characters/ClassSkillQA.tscn").instantiate()
    skills.initial_class = 0
    skills.name = "RenamedSkillArena"
    root.add_child(skills)
    await physics_frame
    await process_frame
    for index in range(8):
        skills.switch_class(index)
        await physics_frame
        await process_frame
        var qa = skills.active
        if index in [0, 1] and not check_left_camera_edge(qa, index):
            return
        var ground = qa.get_node_or_null("TerrainVisuals")
        if ground == null:
            fail("class %d missing shared terrain" % index)
            return
        for n in range(2):
            if ground.get_child(n).polygon != polygons[n]:
                fail("class %d ground or hill polygon differs" % index)
                return
        if qa.get_node("SoftPlatform").position != bridge_position:
            fail("bridge position differs")
            return
        for side in ["LeftBoundary", "RightBoundary"]:
            if qa.get_node(side).position != boundaries[side]:
                fail("boundary differs: " + side)
                return
        for old in ["Floor", "Elevation"]:
            if not qa.get_node(old).get_node("CollisionShape2D").disabled:
                fail("old collision still active: " + old)
                return
        for old in ["PlatformOne", "PlatformTwo", "PlatformThree"]:
            if qa.has_node(old):
                fail("old platform still exists: " + old)
                return
        var bridge = qa.get_node("SoftPlatform/CollisionShape2D")
        if not bridge.one_way_collision or bridge.shape.size != Vector2(256, 12):
            fail("one-way bridge differs")
            return
        var world = qa.get_world_2d().direct_space_state
        var hill = world.intersect_ray(PhysicsRayQueryParameters2D.create(Vector2(320, 100), Vector2(320, 450), 1 << 19))
        var pit = world.intersect_ray(PhysicsRayQueryParameters2D.create(Vector2(768, 400), Vector2(768, 650), 1 << 19))
        if hill.is_empty() or not is_equal_approx(hill.position.y, 368.0) or pit.is_empty() or not is_equal_approx(pit.position.y, 560.0):
            fail("hill or pit perception collision differs")
            return
        for name in ["TestEnemy", "TestEnemy2", "TestAlly"]:
            var actor = qa.get_node_or_null(name)
            if index == 1 and name == "TestEnemy2":
                if actor == null or actor.global_position != bridge.global_position - Vector2(0, 6):
                    fail("Rogue needs a target on top of the one-way bridge")
                    return
            elif actor != null and (actor.position.y != 432.0 or actor.position.x < 896.0 or actor.position.x > 4224.0):
                fail("%s is not positioned on level ground for class %d" % [name, index])
                return
            if actor != null and "patrol_origin" in actor and actor.patrol_origin != actor.global_position.x:
                fail("%s patrol origin does not match its position" % name)
                return
        if index in [3, 4]:
            if qa.living_allies.size() != 2:
                fail("Class %d needs two living support targets" % index)
                return
            for ally in qa.living_allies:
                var feet: Vector2 = ally.global_position
                var floor_ray := PhysicsRayQueryParameters2D.create(feet + Vector2.UP * 256, feet + Vector2.DOWN * 10, 1 << 19)
                var floor_hit: Dictionary = world.intersect_ray(floor_ray)
                if floor_hit.is_empty() or not floor_hit.position.is_equal_approx(feet) or qa.body.global_position.distance_to(feet) > 500.0:
                    fail("Class %d has a living ally buried in terrain or out of range" % index)
                    return
            if index == 4:
                var enemy = qa.get_node("TestEnemy")
                var enemy_health: float = enemy.health
                var first_contact: Vector2 = enemy.global_position + Vector2(-22, -40)
                qa.penance_impact(first_contact, enemy)
                var nearby_shield: float = qa._state(qa.living_allies[1]).shield
                var distant_shield: float = qa._state(qa.living_allies[0]).shield
                if not is_equal_approx(enemy_health - enemy.health, 5.0) or nearby_shield != 4.0 or distant_shield != 0.0:
                    fail("Penance must damage the ground dummy and shield only the nearby ally on first contact")
                    return
        if qa.get_node_or_null("NearForest") != null or qa.get_node_or_null("NightAmbient") != null:
            fail("skill arena contains forest presentation")
            return
    skills.switch_class(1)
    await physics_frame
    if not await check_rogue_bridge_casts(skills.active):
        return
    print("CLASS_QA_TERRAIN_PARITY_OK")
    skills.queue_free()
    await process_frame
    quit()

func check_left_camera_edge(actor: Node2D, index: int) -> bool:
    var saved_position: Vector2 = actor.body.global_position
    actor.body.global_position.x = 180.0
    var camera := actor.get_node("Camera2D") as Camera2D
    camera.global_position.x = 180.0
    if index == 0:
        actor._update_camera()
    else:
        actor._update_camera_and_pointer(1.0)
    actor.body.global_position = saved_position
    if not is_equal_approx(camera.global_position.x, 180.0):
        fail("Class %d camera must follow the actor left of x640 with a renamed arena" % index)
        return false
    return true

func check_rogue_bridge_casts(rogue: Node2D) -> bool:
    var target := rogue.get_node("TestEnemy2") as Area2D
    var aim := target.global_position + Vector2(0, -40)
    rogue.body.global_position = Vector2(705, 540)
    rogue.body.velocity = Vector2(0, 110)
    if not rogue._commit_skill(2, rogue.body.global_position.direction_to(aim), aim):
        fail("Rogue could not Shadowstep upward to the bridge target while falling")
        return false
    if target.root_left <= 0.0 or not rogue.body.global_position.is_equal_approx(Vector2(838, 432)):
        fail("Shadowstep did not root the elevated target and arrive behind it")
        return false

    rogue.body.global_position = Vector2(705, 556)
    rogue.body.velocity = Vector2.ZERO
    rogue.test_health = 50.0
    if not rogue._commit_skill(3, rogue.body.global_position.direction_to(aim), aim):
        fail("Rogue could not start Mutilate toward the bridge target")
        return false
    for frame in range(60):
        await physics_frame
    if target.hits != 1 or not is_equal_approx(rogue.test_health, 54.0):
        fail("Mutilate did not reach the bridge target, hit once and heal 4 HP")
        return false
    return true

func fail(message: String) -> void:
    push_error(message)
    quit(1)
