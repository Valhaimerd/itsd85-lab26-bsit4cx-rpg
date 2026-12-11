extends SceneTree

func _initialize() -> void:
    run.call_deferred()

func run() -> void:
    var scene = load("res://tests/fixtures/class_qa/RogueSkillQA.tscn").instantiate()
    root.add_child(scene)
    current_scene = scene
    await create_timer(0.3).timeout
    var projectile = preload("res://scripts/rogue_test_projectile.gd").new()
    scene.add_child(projectile)
    var upward_impacts: Array[Vector2] = []
    projectile.impacted.connect(func(at: Vector2): upward_impacts.append(at))
    projectile.launch(scene, Vector2(1400, 480), Vector2(0, -500), "dagger")
    await create_timer(0.2).timeout
    if upward_impacts.size() != 1:
        push_error("Dagger must hit the one-way platform from below")
        quit(1)
        return
    var downward = preload("res://scripts/rogue_test_projectile.gd").new()
    scene.add_child(downward)
    var downward_impacts: Array[Vector2] = []
    downward.impacted.connect(func(at: Vector2): downward_impacts.append(at))
    downward.launch(scene, Vector2(1400, 410), Vector2(0, 500), "dagger")
    await create_timer(0.12).timeout
    if downward_impacts.size() != 1:
        push_error("Dagger must hit the one-way platform from above")
        quit(1)
        return
    var solid = preload("res://scripts/rogue_test_projectile.gd").new()
    scene.add_child(solid)
    var impacts: Array[Vector2] = []
    solid.impacted.connect(func(at: Vector2): impacts.append(at))
    solid.launch(scene, Vector2(700, 500), Vector2(0, 500), "dagger")
    await create_timer(0.2).timeout
    if impacts.size() != 1:
        push_error("Dagger must still hit solid ground")
        quit(1)
        return
    var enemy = scene.get_node("TestEnemy")
    enemy.patrol = true
    enemy.apply_root(0.2)
    var x: float = enemy.position.x
    await create_timer(0.12).timeout
    if absf(enemy.position.x - x) > 0.1:
        push_error("Root must stop the moving test enemy")
        quit(1)
        return
    await create_timer(0.25).timeout
    if absf(enemy.position.x - x) < 1.0:
        push_error("Test enemy must resume movement when root ends")
        quit(1)
        return
    print("ROGUE_PHASE2_COLLISION soft platform and root movement passed")
    quit(0)
