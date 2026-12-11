extends SceneTree

const PUSH = preload("res://scripts/class_hit_knockback.gd")
const MANAGER = preload("res://scripts/game_terrain_monsters.gd")

func _initialize() -> void:
    run.call_deferred()

func check(ok: bool, message: String) -> bool:
    if not ok:
        push_error(message)
        quit(1)
    return ok

func stage_with_player(index: int) -> Node2D:
    var stage := load("res://scenes/stages/ancient_forest/Stage1QA.tscn").instantiate() as Node2D
    root.add_child(stage)
    stage.activate_character(index)
    return stage

func spawn(stage: Node2D, species: int, location: Vector2) -> Node2D:
    var manager := MANAGER.new()
    manager.stage_world = stage
    stage.add_child(manager)
    manager.spawn(species, stage.player, false, location)
    manager._finish_appearance()
    return manager.monster_owner

func run() -> void:
    await physics_frame
    var stage := stage_with_player(5)
    var boss := spawn(stage, 10, Vector2(1152, 1279))
    var wolf := spawn(stage, 0, Vector2(1408, 1279))
    var start := boss.global_position
    var cast_at := start
    if not check(not stage.player._place_wall(cast_at) and stage.player.walls.is_empty(), "An overlapping Fire Wall should use invalid placement"): return
    PUSH.push(boss, 1, 24)
    PUSH.skill_push(boss, -1, 12)
    PUSH.skill_push_from(boss, Vector2.ZERO, 1, 8)
    PUSH.push(wolf, 1, 4)
    for species in [6, 7, 8]:
        var heavy := spawn(stage, species, Vector2(1650 + 120 * (species - 6), 1279))
        var x := heavy.global_position.x
        if not check(not PUSH.can_displace(heavy), "Heavy species %d should be knockback immune" % species): return
        PUSH.push(heavy, 1, 24)
        PUSH.skill_push(heavy, -1, 12)
        PUSH.skill_push_from(heavy, Vector2.ZERO, 1, 8)
        stage.player._push_breath_enemy(heavy, Vector2.RIGHT)
        if not check(heavy.global_position.x == x and not heavy.has_node("ClassHitKnockback"), "Forced motion moved a heavy monster"): return
        var before: float = heavy.health
        if not check(heavy.receive_test_hit(5) and heavy.health == before - 5, "Heavy monsters should still take damage"): return
    for i in range(12): await physics_frame
    if not check(is_equal_approx(boss.global_position.x, start.x) and not boss.has_node("ClassHitKnockback"), "Shared knockback moved Leshen"): return
    if not check(boss.receive_test_hit(5) and boss.health == 795 and wolf.global_position.x > 1409.0, "Leshen must still take damage and regular enemies must still get pushed"): return
    if not check(stage.player._place_wall(Vector2(800, 1280)), "Clear Fire Wall placement became invalid"): return
    stage.free()
    await physics_frame

    stage = stage_with_player(4)
    boss = spawn(stage, 10, Vector2(1152, 1279))
    wolf = spawn(stage, 0, Vector2(1180, 1279))
    stage.player.barrier_center = Vector2(1112, 1239)
    start = boss.global_position
    await physics_frame
    stage.player._repel_enemies(0.1)
    if not check(is_equal_approx(boss.global_position.x, start.x) and wolf.global_position.x > 1180.0, "Barrier must repel the Wolf and leave Leshen anchored"): return
    stage.free()
    print("STAGE1_LESHEN_KNOCKBACK_IMMUNITY_OK")
    quit()
