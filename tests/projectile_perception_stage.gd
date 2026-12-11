extends SceneTree

func _initialize() -> void:
    run.call_deferred()

func check(condition: bool, message: String) -> bool:
    if not condition:
        push_error(message)
        quit(1)
    return condition

func run() -> void:
    for path in ["res://scenes/qa/combat/GameTerrainQA.tscn", "res://scenes/stages/ancient_forest/Stage1QA.tscn"]:
        var scene: String = path.get_file().get_basename()
        var world = load(path).instantiate()
        if scene == "GameTerrainQA":
            world.initial_class = 0
        root.add_child(world)
        await process_frame
        if scene == "Stage1QA" and not check(world.activate_character(0), "Stage actor load"): return
        var player = world.active if scene == "GameTerrainQA" else world.player
        var observer = (world if scene == "Stage1QA" else player).get_node("ProjectilePerception")
        player.facing = 1
        for i in range(3): await physics_frame
        var eye: Vector2 = player.body.global_position + Vector2(0, -40)
        var axe = preload("res://scripts/warrior_test_projectile.gd").new()
        player.add_child(axe)
        axe.launch(player, eye + Vector2(-285, 0), Vector2.LEFT * 500, 0.0)
        axe.set_physics_process(false)
        var visual = axe.get_child(0)
        if not check(visual.visibility_layer == 0, "Axe visible in its first frame"): return
        for i in range(3): await physics_frame
        if not check(visual.visibility_layer == 0, scene + ": hidden behind player"): return
        if DisplayServer.get_name() != "headless" and scene == "Stage1QA":
            observer.set_physics_process(false)
            await RenderingServer.frame_post_draw
            var hidden := root.get_texture().get_image()
            visual.visibility_layer = 1
            await RenderingServer.frame_post_draw
            var visible := root.get_texture().get_image()
            var center: Vector2 = root.get_canvas_transform() * visual.global_position
            var box := Rect2i(Vector2i(center) - Vector2i(26, 26), Vector2i(52, 52))
            if not check(hidden.get_region(box).get_data() != visible.get_region(box).get_data(), "Layer gate had no effect in rendered pixels"): return
            observer.set_physics_process(true)
        axe.global_position = eye + Vector2(245, 0)
        for i in range(3): await physics_frame
        if not check(visual.visibility_layer != 0, scene + ": forward projectile hidden"): return
        axe.global_position = eye + Vector2(-50, 0)
        for i in range(3): await physics_frame
        if not check(visual.visibility_layer != 0, scene + ": nearby projectile hidden"): return
        world.free()
        await process_frame

    var stage = load("res://scenes/stages/ancient_forest/Stage1QA.tscn").instantiate()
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
