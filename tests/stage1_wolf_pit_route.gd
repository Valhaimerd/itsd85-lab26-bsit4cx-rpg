extends SceneTree

func _initialize() -> void:
    run.call_deferred()

func run() -> void:
    var left := await climb("left pit", Vector2(1850, 1592), Vector2(1920, 1278))
    var right := await climb("wide hollow", Vector2(6208, 1534), Vector2(6208, 1278))
    quit(0 if left and right else 1)

func climb(label: String, start: Vector2, goal: Vector2) -> bool:
    var stage = load("res://scenes/stages/ancient_forest/Stage1QA.tscn").instantiate()
    root.add_child(stage)
    if not stage.activate_character(0):
        stage.free()
        push_error("Stage player failed to load")
        return false
    stage.player.body.global_position = goal
    var navigation := preload("res://scripts/monster_navigation_map.gd").new()
    navigation.set_terrain(stage.get_node("Terrain"))
    await physics_frame
    await physics_frame
    navigation.mark_ready()
    var manager = preload("res://scripts/game_terrain_monsters.gd").new()
    manager.navigation_map = navigation
    manager.stage_world = stage
    stage.add_child(manager)
    manager.spawn(0, stage.player, true, start)
    var wolf = manager.monster_owner
    while wolf.appearance_locked or not navigation.prepare_profile(wolf.navigator.profile):
        await physics_frame
    if not wolf.receive_damage_from(stage.player, 1.0):
        push_error("Wolf failed to acquire the attacker at %s" % label)
        stage.free()
        return false
    for i in range(1080):
        await physics_frame
        if wolf.global_position.y <= 1282.0 and wolf.is_on_floor() and absf(wolf.global_position.x - goal.x) < 140.0:
            print("STAGE1_WOLF_PIT_EXIT_OK ", label)
            stage.free()
            await process_frame
            return true
    push_error("Wolf failed to reach the player from %s at %s" % [label, wolf.global_position])
    stage.free()
    await process_frame
    return false
