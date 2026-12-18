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
    var initial: Color = enemy.self_modulate
    qa._apply_chill(enemy, 1.0)
    check(enemy.self_modulate != initial, "Chill must tint the affected enemy")
    qa._apply_freeze(enemy, 2.0)
    var freeze := qa.frost_states[enemy.get_instance_id()].freeze_fx as AnimatedSprite2D
    check(is_equal_approx(freeze.to_global(Vector2(0, 8) + freeze.offset).y, enemy.global_position.y),
        "The bottom of the Frozen artwork must follow the recipient's feet")
    qa._advance_frost_status(1.1)
    check(enemy.self_modulate != initial, "Tint must remain while freeze outlasts chill")
    qa._advance_frost_status(1.0)
    check(enemy.self_modulate == initial, "Enemy color must restore when both statuses end")
    qa._start_storm(Vector2(1400, 560))
    var storm: Dictionary = qa.storms.back()
    check(is_equal_approx(storm.cloud.global_position.y, 10.0), "Cloud must be 2.2 times its old 250-unit height")
    enemy.global_position = Vector2(1400, 560)
    await physics_frame
    var shard = preload("res://scripts/frost_projectile.gd").new()
    qa.add_child(shard)
    shard.launch_shard(qa, Vector2(1400, 250), Rect2(1240, 240, 320, 160), storm, 1)
    await create_timer(0.75).timeout
    check(enemy.hits == 0, "Shard must not damage an enemy below the target rectangle")
    var ground_impact := false
    for child in qa.get_children():
        if child is AnimatedSprite2D and child.animation == "blizzard_impact_1" and absf(child.global_position.y - 448.0) < 2.0:
            ground_impact = true
    check(ground_impact, "Shard must continue beyond its damage box and strike the first real surface")
    qa.queue_free()
    await process_frame
    print("FROST_VISUAL_ADJUSTMENTS failures: ", failures)
    quit(1 if failures else 0)
