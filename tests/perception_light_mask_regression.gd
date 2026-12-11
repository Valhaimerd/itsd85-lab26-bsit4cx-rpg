extends SceneTree

func _initialize() -> void:
    run.call_deferred()

func run() -> void:
    var scene = load("res://scenes/qa/characters/ClassTerrainQA.tscn").instantiate()
    scene.initial_class = 0
    root.add_child(scene)
    await process_frame
    scene.switch_class(4)
    var qa = scene.active
    qa._start_barrier()
    await create_timer(0.25).timeout
    var light = get_nodes_in_group("priest_barrier_lights")[0]
    var manager = qa.get_node("SharedPerceptionLighting")
    assert(light.texture is GradientTexture2D and light.get_child_count() == 0)
    qa.facing = -1
    await create_timer(0.08).timeout
    assert(qa.perception_delay > 0.0 and qa.perception_expand == 0.0)
    await create_timer(0.7).timeout
    assert(qa.perception_facing == -1 and qa.perception_delay == 0.0 and qa.perception_expand > 0.9)
    assert(manager.mask_material.get_shader_parameter("facing_dir") == -1.0)
    assert(manager.default_material.get_shader_parameter("shared_perception_mask") == manager.mask_view.get_texture())
    print("PERCEPTION_LIGHT_MASK_REGRESSION_OK")
    scene.queue_free()
    await process_frame
    quit()
