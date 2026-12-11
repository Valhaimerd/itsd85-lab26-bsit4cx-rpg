extends SceneTree

var failures := 0

func _initialize() -> void:
    run.call_deferred()

func check(ok: bool, message: String) -> void:
    if not ok:
        failures += 1
        push_error(message)

func push_steps(qa: Node, enemy: Node2D, start: Vector2, center: Vector2) -> void:
    enemy.global_position = start
    qa.barrier_center = center
    for i in range(40):
        qa._repel_enemies(1.0 / 60.0)

func run() -> void:
    var qa = load("res://tests/fixtures/class_qa/PriestSkillQA.tscn").instantiate()
    root.add_child(qa)
    current_scene = qa
    await create_timer(0.3).timeout
    var enemy = qa.get_node("TestEnemy")
    qa.get_node("TestEnemy2").alive = false

    push_steps(qa, enemy, Vector2(700, 560), Vector2(700, 470))
    check(enemy.global_position.y <= 560.01, "Barrier pushed an enemy below the main floor")
    check(absf(enemy.global_position.x - 700.0) > 1.0, "Grounded enemy should be repelled sideways when the downward path is blocked")

    push_steps(qa, enemy, Vector2(700, 560), Vector2(750, 470))
    check(enemy.global_position.y <= 560.01 and enemy.global_position.x < 699.0, "Diagonal repulsion should slide left along the floor")

    push_steps(qa, enemy, Vector2(1400, 448), Vector2(1400, 358))
    check(enemy.global_position.y <= 448.01, "Barrier pushed an enemy through a one-way platform")
    check(absf(enemy.global_position.x - 1400.0) > 1.0, "Enemy standing on a platform should be repelled sideways")

    push_steps(qa, enemy, Vector2(1400, 410), Vector2(1400, 320))
    check(enemy.global_position.y <= 448.01, "Airborne enemy was pushed through a lower platform")

    push_steps(qa, enemy, Vector2(980, 560), Vector2(900, 520))
    check(enemy.global_position.x + 22.0 <= 1020.01, "Barrier pushed an enemy collider into a wall")
    check(enemy.global_position.y <= 560.01, "Wall-blocked enemy was pushed below the floor")

    push_steps(qa, enemy, Vector2(800, 350), Vector2(800, 260))
    check(enemy.global_position.y > 355.0, "Airborne enemy should still be pushed vertically in open space")

    enemy.global_position = Vector2(700, 560)
    qa.barrier_center = Vector2(700, 470)
    qa.barrier_left = 1.0
    await create_timer(0.5).timeout
    check(enemy.global_position.y <= 560.01 and enemy.global_position.x > 701.0, "Live physics ticks must keep a grounded enemy above the floor")
    qa.barrier_left = 0.0

    qa.queue_free()
    await process_frame
    if failures == 0:
        print("Priest Barrier terrain checks passed")
    quit(1 if failures else 0)
