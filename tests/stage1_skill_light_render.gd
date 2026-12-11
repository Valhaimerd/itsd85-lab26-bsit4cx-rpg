extends SceneTree

func _initialize() -> void:
    run.call_deferred()

func disable_lights(node: Node) -> void:
    if node is PointLight2D:
        node.enabled = false
    for child in node.get_children():
        disable_lights(child)

func capture() -> Image:
    await RenderingServer.frame_post_draw
    return root.get_texture().get_image()

func light_delta(lit: Image, unlit: Image, point: Vector2) -> float:
    var difference := 0.0
    for y in range(maxi(0, int(point.y) - 60), mini(lit.get_height(), int(point.y) + 60)):
        for x in range(maxi(0, int(point.x) - 60), mini(lit.get_width(), int(point.x) + 60)):
            var a := lit.get_pixel(x, y)
            var b := unlit.get_pixel(x, y)
            difference += maxf(0.0, (a.r + a.g + a.b) - (b.r + b.g + b.b))
    return difference

func run() -> void:
    var stage = load("res://scenes/stages/ancient_forest/Stage1QA.tscn").instantiate()
    root.add_child(stage)
    await process_frame
    assert(stage.activate_character(5))
    await create_timer(1.0).timeout
    disable_lights(stage)
    var fx = stage.player._make_effect("fireball_flight")
    fx.visible = false
    fx.position = stage.player.body.position + Vector2(300, -40)
    stage.player.add_child(fx)
    await create_timer(0.5).timeout
    var lights = get_nodes_in_group("terrain_skill_lights")
    assert(lights.size() == 1 and lights[0].energy > 0.0)
    var light = lights[0]
    var point: Vector2 = root.get_canvas_transform() * light.global_position
    stage.player.facing = 1
    await create_timer(0.8).timeout
    var visible_lit := await capture()
    light.enabled = false
    await create_timer(0.15).timeout
    var visible_unlit := await capture()
    var visible_delta := light_delta(visible_lit, visible_unlit, point)
    stage.player.facing = -1
    await create_timer(0.8).timeout
    var hidden_unlit := await capture()
    light.enabled = true
    await create_timer(0.15).timeout
    var hidden_lit := await capture()
    var hidden_delta := light_delta(hidden_lit, hidden_unlit, point)
    print("STAGE1_RENDER_LIGHT visible=", visible_delta, " hidden=", hidden_delta)
    if visible_delta < 5.0 or hidden_delta > visible_delta * 0.2:
        push_error("Stage1 light illumination or perception masking failed")
        quit(1)
        return
    print("STAGE1_RENDER_LIGHT_OK")
    stage.free()
    quit(0)
