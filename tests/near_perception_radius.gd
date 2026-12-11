extends SceneTree

func _initialize() -> void:
    run.call_deferred()

func run() -> void:
    var arena = load("res://scenes/qa/characters/ClassTerrainQA.tscn").instantiate()
    arena.initial_class = 0
    root.add_child(arena)
    await process_frame
    var qa = arena.active
    var enemy = qa.get_node("TestEnemy")
    enemy.set_physics_process(false)
    qa.set_physics_process(false)
    qa.perception_facing = 1
    qa.perception_delay = 1.0
    qa.perception_expand = 0.0
    enemy.global_position = qa.body.global_position + Vector2(-90, 0)
    enemy.modulate.a = 0.0
    load("res://scripts/terrain_perception.gd").update(qa, qa.body, 1, 0.1)
    assert(enemy.modulate.a > 0.4)
    enemy.global_position = qa.body.global_position + Vector2(-110, 0)
    enemy.modulate.a = 1.0
    load("res://scripts/terrain_perception.gd").update(qa, qa.body, 1, 0.1)
    assert(enemy.modulate.a < 0.6)
    var overlay = qa.perception_overlay.material
    var mask = qa.get_node("SharedPerceptionLighting").mask_material
    await process_frame
    assert(overlay.get_shader_parameter("near_inner") == 80.0 and overlay.get_shader_parameter("near_outer") == 120.0)
    assert(mask.get_shader_parameter("near_inner") == 80.0 and mask.get_shader_parameter("near_outer") == 120.0)
    print("NEAR_PERCEPTION_RADIUS_OK")
    arena.queue_free()
    await process_frame
    quit()
