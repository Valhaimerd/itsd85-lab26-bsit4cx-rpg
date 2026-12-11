extends SceneTree

func _initialize() -> void:
    run.call_deferred()

func run() -> void:
    var previous := root.content_scale_mode
    root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    var host := Node2D.new()
    root.add_child(host)
    load("res://scripts/terrain_environment_builder.gd").use_mobile_render_resolution(host)
    assert(root.content_scale_mode == Window.CONTENT_SCALE_MODE_VIEWPORT)
    host.queue_free()
    await process_frame
    assert(root.content_scale_mode == Window.CONTENT_SCALE_MODE_CANVAS_ITEMS)
    root.content_scale_mode = previous
    print("MOBILE_VIEWPORT_LIFECYCLE_OK")
    quit()
