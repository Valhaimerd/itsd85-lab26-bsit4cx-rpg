extends SceneTree

func _initialize() -> void:
    run.call_deferred()

func capture() -> Image:
    await RenderingServer.frame_post_draw
    return root.get_texture().get_image()

func run() -> void:
    var arena = load("res://scenes/qa/characters/ClassTerrainQA.tscn").instantiate()
    arena.initial_class = 0
    root.add_child(arena)
    await process_frame
    arena.switch_class(4)
    var qa = arena.active
    qa.get_node("SharedPerceptionLighting").mask_resolution_scale = 0.5
    qa._start_barrier()
    await create_timer(0.4).timeout
    qa.body.global_position.x += 300
    qa.body.get_node("CharacterLight").enabled = false
    qa.facing = 1
    await create_timer(0.8).timeout
    var light = get_nodes_in_group("priest_barrier_lights")[0]
    var hidden := await capture()
    light.enabled = false
    await create_timer(0.2).timeout
    var baseline := await capture()
    light.enabled = true
    qa.facing = -1
    await create_timer(0.8).timeout
    var visible := await capture()
    var point := Vector2i(480, 380)
    var hidden_pixel := hidden.get_pixelv(point)
    var baseline_pixel := baseline.get_pixelv(point)
    var visible_pixel := visible.get_pixelv(point)
    print("TERRAIN_RENDER hidden=", hidden_pixel, " baseline=", baseline_pixel, " visible=", visible_pixel)
    if absf(hidden_pixel.r - baseline_pixel.r) > 0.08 or visible_pixel.r - baseline_pixel.r < 0.05:
        push_error("Barrier light masking failed in the terrain renderer")
        quit(1)
        return
    print("SHARED_LIGHT_TERRAIN_RENDER_OK")
    arena.queue_free()
    quit(0)
