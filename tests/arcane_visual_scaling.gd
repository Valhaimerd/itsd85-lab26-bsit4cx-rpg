extends SceneTree

var failures := 0

func check(ok: bool, message: String) -> void:
    if not ok:
        failures += 1
        push_error(message)

func _initialize() -> void:
    run.call_deferred()

func run() -> void:
    var qa = load("res://tests/fixtures/class_qa/ArcaneMageSkillQA.tscn").instantiate()
    root.add_child(qa)
    current_scene = qa
    await create_timer(0.3).timeout
    var enemy = qa.get_node("TestEnemy")
    qa.fissile_cooldown = 3.0
    qa._begin_arcane(0)
    qa.transition = "rogue_arcane_hold"
    qa.arcane_target = enemy
    qa._release_arcane(0)
    var found := false
    for child in enemy.get_children():
        if child is AnimatedSprite2D and child.animation == &"blast_target_pop":
            found = child.scale.is_equal_approx(Vector2(3, 3))
    check(found, "Arcane Blast impact must be 1.5 times its previous visual size")
    qa._cancel_arcane()
    var missile = preload("res://scripts/arcane_missile.gd").new()
    qa.add_child(missile)
    missile.launch(qa, Vector2(410, 500), enemy, Vector2.RIGHT)
    var visual := missile.get_child(0) as AnimatedSprite2D
    check(visual.scale.is_equal_approx(Vector2(3, 3)), "Arcane Missile flight must be 1.5 times its previous visual size")
    qa._begin_arcane(2)
    qa.transition = "rogue_arcane_channel"
    qa._update_beam_visual()
    check(is_equal_approx(qa.BEAM_WIDTH, 18.2) and is_equal_approx(qa.beam_line.width, 18.2), "Beam damage and visual width must increase by 1.3 times")
    check(qa.beam_start.scale.is_equal_approx(Vector2(2.6, 2.6)), "Beam start must scale uniformly by 1.3 times")
    qa._cancel_arcane()
    qa.facing = 1
    qa.skill_aim[2] = Vector2(100, 0)
    var collider: CollisionShape2D
    for child in enemy.get_children():
        if child is CollisionShape2D:
            collider = child
            break
    var small_shape := RectangleShape2D.new()
    small_shape.size = Vector2(1, 1)
    collider.shape = small_shape
    collider.position = Vector2.ZERO
    var origin: Vector2 = qa.body.global_position + qa._staff_tip_offset()
    enemy.global_position = origin + Vector2(100, 8.5)
    await physics_frame
    await physics_frame
    var before: int = enemy.hits
    qa._beam_tick()
    check(enemy.hits == before + 1, "Beam must hit within the added width beyond the old boundary")
    enemy.global_position = origin + Vector2(100, 10.5)
    await physics_frame
    await physics_frame
    before = enemy.hits
    qa._beam_tick()
    check(enemy.hits == before, "Beam must not hit beyond its widened visual boundary")
    qa.queue_free()
    await process_frame
    print("ARCANE_VISUAL_SCALING failures: ", failures)
    quit(1 if failures else 0)
