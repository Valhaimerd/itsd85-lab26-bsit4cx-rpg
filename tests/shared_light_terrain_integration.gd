extends SceneTree

func _initialize() -> void:
    run.call_deferred()

func run() -> void:
    var arena = load("res://scenes/qa/characters/ClassTerrainQA.tscn").instantiate()
    arena.initial_class = 0
    root.add_child(arena)
    await process_frame
    var qa = arena.active
    await create_timer(0.2).timeout
    assert(qa.has_node("SharedPerceptionLighting"))
    assert(qa.body.get_node("CharacterLight").get_child_count() == 0)
    var manager = qa.get_node("SharedPerceptionLighting")
    assert(manager.mask_view.get_texture() != null)
    manager.mask_resolution_scale = 0.5
    await process_frame
    await process_frame
    assert(manager.mask_view.size == Vector2i(Vector2(qa.get_viewport().get_visible_rect().size) * 0.5))
    assert(qa.get_node("ForestPlants").get_child(0).material != null)
    arena.switch_class(4)
    qa = arena.active
    qa._start_barrier()
    await create_timer(0.2).timeout
    var light = get_nodes_in_group("priest_barrier_lights")[0]
    assert(light.get_child_count() == 0)
    assert(light.texture is GradientTexture2D)
    print("SHARED_LIGHT_TERRAIN_INTEGRATION_OK")
    arena.queue_free()
    await process_frame
    quit()
