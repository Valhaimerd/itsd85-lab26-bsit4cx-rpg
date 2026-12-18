extends SceneTree

const PRACTICE_ENEMIES := {
    "TestEnemy": Vector2(2180, 432),
    "TestEnemy2": Vector2(768, 432),
    "UpperPlatformEnemy": Vector2(2432, 432),
    "LowerPlatformEnemy": Vector2(2688, 560),
    "LowerPlatformEnemy2": Vector2(2496, 560),
}
const PRACTICE_ALLIES := {
    "TestAlly": Vector2(1850, 432),
    "TestAlly2": Vector2(2080, 432),
}

func _initialize() -> void:
    call_deferred("run_test")

func run_test() -> void:
    var terrain = load("res://scenes/qa/characters/ClassTerrainQA.tscn").instantiate()
    terrain.initial_class = 0
    root.add_child(terrain)
    await physics_frame
    var reference = terrain.active
    var reference_world: PhysicsDirectSpaceState2D = reference.get_world_2d().direct_space_state
    if not has_solid_surfaces(reference_world, {2432: 432.0, 2688: 432.0}):
        fail("Class Terrain must retain flat ground beyond the main dummy")
        return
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
        var world: PhysicsDirectSpaceState2D = qa.get_world_2d().direct_space_state
        if not has_solid_surfaces(world, {320: 368.0, 768: 560.0}):
            fail("The shared hill and left pit must retain their solid collision")
            return
        if not has_solid_surfaces(world, {2180: 432.0, 2432: 688.0, 2688: 688.0, 2944: 432.0}):
            fail("The practice shaft needs two raised banks and a solid floor two cells down")
            return
        if not check_platform(qa, "UpperPracticePlatform", Vector2(2432, 432), 256.0):
            return
        if not check_platform(qa, "LowerPracticePlatform", Vector2(2560, 560), 512.0):
            return
        for enemy_name in PRACTICE_ENEMIES:
            var enemy := qa.get_node_or_null(enemy_name) as Area2D
            if enemy == null or enemy.global_position != PRACTICE_ENEMIES[enemy_name] or not enemy.is_in_group("rogue_test_enemies"):
                fail("Class %d is missing a combat target in the correct position: %s" % [index, enemy_name])
                return
            if "patrol_origin" in enemy and enemy.patrol_origin != enemy.global_position.x:
                fail("%s patrol origin does not match its position" % enemy_name)
                return
        for ally_name in PRACTICE_ALLIES:
            var ally := qa.get_node_or_null(ally_name) as Node2D
            if ally == null or not ally.alive or ally.global_position != PRACTICE_ALLIES[ally_name]:
                fail("Class %d is missing a living support target in the correct position: %s" % [index, ally_name])
                return
        if index in [3, 4]:
            if qa.living_allies != [qa.get_node("TestAlly"), qa.get_node("TestAlly2")]:
                fail("Class %d needs two living support targets" % index)
                return
            for ally in qa.living_allies:
                var feet: Vector2 = ally.global_position
                if not is_equal_approx(surface_y(world, feet.x), feet.y) or qa.body.global_position.distance_to(feet) > 500.0:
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
    skills.switch_class(0)
    if not await check_platform_traversal(skills.active):
        return
    print("CLASS_QA_TERRAIN_PARITY_OK")
    skills.queue_free()
    await process_frame
    quit()

func has_solid_surfaces(world: PhysicsDirectSpaceState2D, expected_heights: Dictionary) -> bool:
    for x in expected_heights:
        if not is_equal_approx(surface_y(world, x), expected_heights[x]):
            return false
    return true

func surface_y(world: PhysicsDirectSpaceState2D, x: float) -> float:
    var hit := world.intersect_ray(PhysicsRayQueryParameters2D.create(Vector2(x, 100), Vector2(x, 800), 1 << 19))
    return INF if hit.is_empty() else hit.position.y

func check_platform(qa: Node2D, platform_name: String, top_center: Vector2, width: float) -> bool:
    var platform := qa.find_child(platform_name, true, false) as StaticBody2D
    if platform == null or not platform.is_in_group("qa_drop_platform") or platform.collision_layer & (1 << 19) != 0:
        fail("%s must be a drop-through platform that allows perception" % platform_name)
        return false
    var shapes := platform.find_children("*", "CollisionShape2D", false, false)
    if shapes.size() != 1:
        fail("%s must have one rectangular collision strip" % platform_name)
        return false
    var collider := shapes[0] as CollisionShape2D
    var shape := collider.shape as RectangleShape2D
    if shape == null or not collider.one_way_collision or shape.size != Vector2(width, 8) or collider.global_position - Vector2(0, 4) != top_center:
        fail("%s must place a thin one-way strip on the forest grid" % platform_name)
        return false
    return true

func check_platform_traversal(warrior: Node2D) -> bool:
    var body: CharacterBody2D = warrior.body
    body.global_position = Vector2(2432, 412)
    body.velocity = Vector2.ZERO
    if not await wait_for_surface(body, 432.0):
        fail("Warrior could not land on the new upper one-way platform")
        return false
    for expected_y in [560.0, 688.0]:
        warrior.last_down_ms = Time.get_ticks_msec() - 1000
        Input.action_press("qa_crouch")
        await physics_frame
        Input.action_release("qa_crouch")
        await physics_frame
        Input.action_press("qa_crouch")
        await physics_frame
        Input.action_release("qa_crouch")
        if not await wait_for_surface(body, expected_y):
            fail("Warrior could not drop through to the practice surface at y=%d" % expected_y)
            return false
    for expected_y in [560.0, 432.0]:
        Input.action_press("qa_jump")
        await physics_frame
        await physics_frame
        Input.action_release("qa_jump")
        if not await wait_for_surface(body, expected_y):
            fail("Warrior could not jump back to the practice platform at y=%d" % expected_y)
            return false
    return true

func wait_for_surface(body: CharacterBody2D, expected_y: float) -> bool:
    for frame in range(80):
        await physics_frame
        if body.is_on_floor() and absf(body.global_position.y - expected_y) < 2.0:
            return true
    return false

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
    var body: CharacterBody2D = rogue.body
    body.global_position = Vector2(705, 500)
    body.velocity = Vector2(0, 110)
    for frame in range(3):
        await physics_frame
    if body.is_on_floor():
        fail("Rogue must be falling below the bridge for the airborne cast check")
        return false
    for slot in [2, 3]:
        if rogue._commit_skill(slot, body.global_position.direction_to(aim), aim) or rogue.skill_cooldowns[slot] > 0.0:
            fail("Airborne Rogue must not commit slot %d or start its cooldown" % slot)
            return false
    if not await wait_for_surface(body, 560.0):
        fail("Rogue did not land beneath the bridge")
        return false
    if not rogue._commit_skill(2, body.global_position.direction_to(aim), aim):
        fail("Grounded Rogue could not Shadowstep up to the bridge target")
        return false
    if target.root_left <= 0.0 or not body.global_position.is_equal_approx(Vector2(838, 432)):
        fail("Shadowstep did not root the elevated target and arrive behind it")
        return false

    body.global_position = Vector2(705, 556)
    body.velocity = Vector2.ZERO
    rogue.test_health = 50.0
    if not await wait_for_surface(body, 560.0):
        fail("Rogue did not settle beneath the bridge before Mutilate")
        return false
    if not rogue._commit_skill(3, body.global_position.direction_to(aim), aim):
        fail("Grounded Rogue could not start Mutilate toward the bridge target")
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
