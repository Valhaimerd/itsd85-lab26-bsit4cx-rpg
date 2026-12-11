extends SceneTree

var failures := 0

func check(ok: bool, message: String) -> void:
    if not ok:
        failures += 1
        push_error(message)

func _initialize() -> void:
    run.call_deferred()

func run() -> void:
    var qa = load("res://tests/fixtures/class_qa/FrostMageSkillQA.tscn").instantiate()
    root.add_child(qa)
    current_scene = qa
    await create_timer(0.3).timeout
    qa.set_physics_process(false)
    var enemy = qa.get_node("TestEnemy")
    enemy.global_position = Vector2(500, 560)
    await physics_frame
    qa._start_storm(Vector2(500, 560))
    var storm: Dictionary = qa.storms.back()
    var shard = preload("res://scripts/frost_projectile.gd").new()
    qa.add_child(shard)
    shard.launch_shard(qa, Vector2(500, 350), Rect2(340, 300, 320, 260), storm, 1)
    qa._advance_storms(21.0)
    var before: float = shard.global_position.y
    await create_timer(0.15).timeout
    check(is_instance_valid(shard) and shard.global_position.y > before, "Existing ice continues falling after the storm expires")
    check(qa.storms.is_empty(), "Expired storms must not spawn further ice")
    await create_timer(0.45).timeout
    check(enemy.hits == 0, "The existing storm damage cutoff remains in force")
    var ground_impact := false
    for child in qa.get_children():
        if child is AnimatedSprite2D and child.animation == "blizzard_impact_1" and absf(child.global_position.y - 560.0) < 2.0:
            ground_impact = true
    check(ground_impact and not is_instance_valid(shard), "Ice reaches actual ground and plays its impact after expiry")
    var reset_shard = preload("res://scripts/frost_projectile.gd").new()
    qa.add_child(reset_shard)
    reset_shard.launch_shard(qa, Vector2(500, 350), Rect2(340, 300, 320, 260), storm, 1)
    var reset := InputEventKey.new()
    reset.physical_keycode = KEY_R
    reset.pressed = true
    qa._input(reset)
    await process_frame
    check(not is_instance_valid(reset_shard), "Reset removes even shards from already-expired storms")
    qa.queue_free()
    await process_frame
    print("FROST_BLIZZARD_SHARD_EXPIRY failures: ", failures)
    quit(1 if failures else 0)
