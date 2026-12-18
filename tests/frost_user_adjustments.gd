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
    enemy.global_position = Vector2(795, 555)
    await physics_frame
    var exclusions: Array[RID] = qa._lance_platform_exclusions()
    check(exclusions.has(qa.get_node("SoftPlatform").get_rid()), "Ice Lance guide must exclude the same one-way platform")
    var lance = preload("res://scripts/frost_projectile.gd").new()
    qa.add_child(lance)
    lance.launch(qa, "lance", 2, Vector2(795, 390), Vector2.DOWN, 0.0)
    await create_timer(0.35).timeout
    check(enemy.hits == 1, "Ice Lance must pass the one-way platform and hit the enemy below")
    qa._blizzard_shard_hit(enemy)
    check(enemy.slow_left > 0.0, "Blizzard shard contact must slow")
    qa.winter_ready = true
    qa._frost_projectile_hit(0, "icicle", enemy.global_position, enemy)
    check(qa.get("winter_cooldown") != null and is_equal_approx(qa.get("winter_cooldown"), 10.0), "Winter's Chill must enter a ten-second cooldown after Icicle consumes it")
    qa._frost_skill_delivered(1)
    check(not qa.winter_ready, "Class skills must not arm Winter's Chill while it is on cooldown")
    qa.winter_cooldown = 0.1
    qa._physics_process(0.2)
    check(qa.winter_cooldown == 0.0 and not qa.winter_ready, "Cooldown expiry alone must not arm the passive")
    qa._frost_skill_delivered(1)
    check(qa.winter_ready, "A later class skill can arm the passive after the cooldown")
    qa._frost_projectile_hit(2, "icicle", enemy.global_position, enemy)
    check(qa.winter_ready, "An Icicle projectile from a tier slot must leave the charge ready")
    qa._frost_projectile_hit(0, "lance", enemy.global_position, enemy)
    check(not qa.winter_ready and qa.winter_cooldown == 10.0, "A Lance projectile from the weapon slot consumes the charge")
    qa.winter_cooldown = 0.0
    qa._frost_skill_delivered(0)
    check(not qa.winter_ready, "Delivering a weapon skill does not ready the passive")
    qa.queue_free()
    await process_frame
    print("FROST_USER_ADJUSTMENTS failures: ", failures)
    quit(1 if failures else 0)
