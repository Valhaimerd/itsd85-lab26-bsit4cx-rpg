extends SceneTree

func _initialize() -> void:
    run.call_deferred()

func check(condition: bool, message: String) -> bool:
    if not condition:
        push_error(message)
        quit(1)
    return condition

func run() -> void:
    for path in [
        "res://scenes/qa/characters/ClassSkillQA.tscn",
        "res://scenes/qa/characters/ClassTerrainQA.tscn",
        "res://scenes/qa/combat/GameTerrainQA.tscn",
        "res://scenes/stages/Stage1/Stage1QA.tscn",
    ]:
        var scene: String = path.get_file().get_basename()
        var world = load(path).instantiate()
        if scene != "Stage1QA":
            world.initial_class = 0
        root.add_child(world)
        await process_frame
        if scene == "Stage1QA" and not check(world.activate_character(0), "Stage actor load"): return
        var player = world.player if scene == "Stage1QA" else world.active
        var observer_host: Node = world if scene == "Stage1QA" else player
        if scene == "ClassSkillQA":
            observer_host = player.get_node("ClassPerception")
        var observer := observer_host.get_node("ProjectilePerception")
        player.facing = 1
        for i in range(3): await physics_frame
        var eye: Vector2 = player.body.global_position + Vector2(0, -40)
        var axe = preload("res://scripts/warrior_test_projectile.gd").new()
        player.add_child(axe)
        axe.launch(player, eye + Vector2(-285, 0), Vector2.LEFT * 500, 0.0)
        axe.set_physics_process(false)
        var visual = axe.get_child(0)
        if not check(visual.visibility_layer == 0, scene + ": axe visible in its first frame"): return
        for i in range(3): await physics_frame
        if not check(visual.visibility_layer == 0, scene + ": hidden behind player"): return
        if DisplayServer.get_name() != "headless" and scene == "Stage1QA":
            observer.set_physics_process(false)
            await RenderingServer.frame_post_draw
            var hidden := root.get_texture().get_image()
            visual.visibility_layer = 1
            var hidden_alpha: float = visual.self_modulate.a
            visual.self_modulate.a = 1.0
            await RenderingServer.frame_post_draw
            var visible := root.get_texture().get_image()
            var center: Vector2 = root.get_canvas_transform() * visual.global_position
            var box := Rect2i(Vector2i(center) - Vector2i(26, 26), Vector2i(52, 52))
            if not check(hidden.get_region(box).get_data() != visible.get_region(box).get_data(), "Layer gate had no effect in rendered pixels"): return
            visual.visibility_layer = 0
            visual.self_modulate.a = hidden_alpha
            observer.set_physics_process(true)
        axe.global_position = eye + Vector2(245, 0)
        for i in range(3): await physics_frame
        if not check(visual.visibility_layer != 0 and visual.self_modulate.a > 0.0 and visual.self_modulate.a < 1.0,
            scene + ": forward projectile must fade in"): return
        await create_timer(0.26).timeout
        var revealed_alpha: float = visual.self_modulate.a
        player.facing = -1
        for i in range(4): await physics_frame
        if not check(visual.visibility_layer != 0 and visual.self_modulate.a < revealed_alpha and visual.self_modulate.a > 0.0,
            scene + ": turning away must fade the projectile without hiding it immediately"): return
        await create_timer(1.25).timeout
        if not check(visual.visibility_layer == 0 and is_zero_approx(visual.self_modulate.a),
            scene + ": the faded projectile must be fully hidden outside perception"): return
        player.facing = 1
        await create_timer(0.24).timeout
        if not check(visual.visibility_layer != 0 and visual.self_modulate.a > 0.5,
            scene + ": looking back must reveal the projectile again"): return
        axe.global_position = eye + Vector2(-285, 0)
        for i in range(3): await physics_frame
        if not check(visual.visibility_layer != 0 and visual.self_modulate.a > 0.0 and visual.self_modulate.a < 0.95,
            scene + ": moving outside perception must start a fade"): return
        axe.global_position = eye + Vector2(-50, 0)
        for i in range(3): await physics_frame
        if not check(visual.visibility_layer != 0, scene + ": nearby projectile hidden"): return
        if scene in ["ClassSkillQA", "ClassTerrainQA"]:
            world.switch_class(5)
            if not check(not is_instance_valid(observer) and not is_instance_valid(visual), scene + ": old projectile observer or visual survived the class switch"): return
            if not await check_qa_fireball(world.active, scene): return
        elif scene == "GameTerrainQA":
            var persistent := Node2D.new()
            persistent.self_modulate.a = 0.65
            world.add_child(persistent)
            persistent.global_position = eye + Vector2(-245, 0)
            observer._register(persistent, false)
            for i in range(3): await physics_frame
            world.switch_class(5)
            var new_observer = world.active.get_node("ProjectilePerception")
            persistent.global_position = eye + Vector2(245, 0)
            await create_timer(0.32).timeout
            if not check(not is_instance_valid(observer) and new_observer.opacity_for(persistent) > 0.9
                and persistent.self_modulate.a > 0.60 and persistent.self_modulate.a <= 0.65,
                "Game Terrain QA must transfer surviving projectile fades and their authored opacity on a class switch"): return
        world.free()
        await process_frame

    var stage = load("res://scenes/stages/Stage1/Stage1QA.tscn").instantiate()
    root.add_child(stage)
    stage.activate_character(5)
    var actor = stage.player
    await physics_frame
    var launch: Vector2 = actor.body.global_position + Vector2(-290, -40)
    var fireball = preload("res://scripts/fire_test_effect.gd").new()
    actor.add_child(fireball)
    fireball.launch(actor, "fireball", launch, Vector2.LEFT)
    fireball.set_physics_process(false)
    await create_timer(0.32).timeout
    var lights := get_nodes_in_group("terrain_skill_lights")
    if not check(fireball.visual.visibility_layer == 0 and lights.size() == 1 and is_zero_approx(lights[0].energy), "Fireball sprite or glow leaked behind player"): return
    fireball.global_position = actor.body.global_position + Vector2(220, -40)
    await create_timer(0.13).timeout
    if not check(fireball.visual.visibility_layer != 0 and lights[0].energy > 0.1, "Fireball and light did not return"): return
    var manager = preload("res://scripts/game_terrain_monsters.gd").new()
    stage.add_child(manager)
    manager.spawn(3, actor, false)
    var web = preload("res://scripts/monster_spider_web.gd").new()
    manager.add_child(web)
    web.speed = 500.0
    web.launch(launch, Vector2.RIGHT, manager.monster_owner)
    for i in range(3): await physics_frame
    if not check(web.get_child(0).visibility_layer == 0, "Monster web leaked while behind the player"): return
    var before: float = actor.test_health
    await create_timer(0.8).timeout
    if not check(actor.test_health < before, "Perception prevented monster hit"): return
    stage.free()
    print("PROJECTILE_PERCEPTION_OK")
    quit()

func check_qa_fireball(actor: Node2D, scene: String) -> bool:
    for i in range(3): await physics_frame
    var eye: Vector2 = actor.body.global_position + Vector2(0, -40)
    var fireball := preload("res://scripts/fire_test_effect.gd").new()
    actor.add_child(fireball)
    fireball.launch(actor, "fireball", eye + Vector2(-290, 0), Vector2.LEFT)
    fireball.set_physics_process(false)
    await create_timer(0.2).timeout
    var lights := get_nodes_in_group("terrain_skill_lights").filter(func(light): return light.source.get_ref() == fireball.visual)
    if not check(fireball.visual.visibility_layer == 0 and lights.size() == 1 and is_zero_approx(lights[0].energy), scene + ": Fireball sprite or light leaked after a class switch"): return false
    fireball.global_position = eye + Vector2(220, 0)
    for i in range(3): await physics_frame
    if not check(fireball.visual.visibility_layer != 0 and lights[0].energy > 0.1, scene + ": forward Fireball and light did not reveal"): return false

    var blocker := StaticBody2D.new()
    blocker.collision_layer = 1 << 19
    blocker.collision_mask = 0
    var collision := CollisionShape2D.new()
    var shape := RectangleShape2D.new()
    shape.size = Vector2(8, 96)
    collision.shape = shape
    blocker.add_child(collision)
    actor.add_child(blocker)
    blocker.global_position = eye + Vector2(160, 0)
    for i in range(3): await physics_frame
    if not check(fireball.visual.visibility_layer != 0 and fireball.visual.self_modulate.a > 0.0
        and fireball.visual.self_modulate.a < 1.0 and lights[0].energy > 0.0,
        scene + ": a solid sight blocker must fade the Fireball and its light"): return false
    await create_timer(1.25).timeout
    if not check(fireball.visual.visibility_layer == 0 and is_zero_approx(lights[0].energy), scene + ": Fireball leaked behind a solid sight blocker"): return false

    var impact: AnimatedSprite2D = actor._play_effect_at("fireball_impact", eye + Vector2(-155, 0))
    for i in range(3): await physics_frame
    if not check(impact.visibility_layer == 0, scene + ": unseen Fireball impact was visible"): return false
    impact.global_position = eye + Vector2(156, 0)
    for i in range(3): await physics_frame
    return check(impact.visibility_layer != 0, scene + ": visible contact at the near face of a wall was hidden")
