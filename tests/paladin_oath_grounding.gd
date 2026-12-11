extends SceneTree

func _initialize() -> void:
    run.call_deferred()

func run() -> void:
    var arena = load("res://scenes/qa/characters/ClassTerrainQA.tscn").instantiate()
    arena.initial_class = 0
    root.add_child(arena)
    await process_frame
    arena.switch_class(3)
    var qa = arena.active
    await create_timer(0.2).timeout
    qa._drop_hammer(qa.body)
    var hammer: AnimatedSprite2D
    for child in qa.get_children():
        if child is AnimatedSprite2D and child.animation == "oath_hammer":
            hammer = child
    assert(hammer != null)
    assert(hammer.z_as_relative == false and hammer.z_index > 1)
    assert(hammer.global_position.y < qa.body.global_position.y - 400.0)
    var overhead := StaticBody2D.new()
    overhead.collision_layer = 1
    var overhead_shape := CollisionShape2D.new()
    var box := RectangleShape2D.new()
    box.size = Vector2(200, 20)
    overhead_shape.shape = box
    overhead.add_child(overhead_shape)
    qa.add_child(overhead)
    overhead.global_position = qa.body.global_position + Vector2(0, -250)
    await create_timer(0.42).timeout
    var impact: AnimatedSprite2D
    for child in qa.get_children():
        if child is AnimatedSprite2D and child.animation == "oath_impact":
            impact = child
    assert(impact != null and qa.self_oath_remaining > 0.0)
    assert(absf(impact.global_position.y + 25.0 * impact.scale.y - qa.body.global_position.y) < 1.0)
    impact.queue_free()
    overhead.queue_free()
    qa.body.global_position = Vector2(700, 560)
    qa.body.velocity = Vector2.ZERO
    await create_timer(0.2).timeout
    qa._drop_hammer(qa.body)
    await create_timer(0.42).timeout
    impact = null
    for child in qa.get_children():
        if child is AnimatedSprite2D and child.animation == "oath_impact":
            impact = child
    assert(impact != null)
    assert(absf(impact.global_position.y + 25.0 * impact.scale.y - qa.body.global_position.y) < 1.0)
    assert(qa.body.global_position.y > 500.0)
    print("PALADIN_OATH_GROUNDING_OK")
    arena.queue_free()
    await process_frame
    quit()
