extends SceneTree

func _initialize() -> void:
    run.call_deferred()

func capture() -> Image:
    await RenderingServer.frame_post_draw
    return root.get_texture().get_image()

func run() -> void:
    root.size = Vector2i(800, 600)
    var world := Node2D.new()
    root.add_child(world)
    var ambient := CanvasModulate.new()
    ambient.color = Color(0.3, 0.3, 0.3)
    world.add_child(ambient)
    var rect := ColorRect.new()
    rect.size = Vector2(2000, 1500)
    rect.color = Color(0.4, 0.4, 0.4)
    var shader := Shader.new()
    var mask_view := SubViewport.new()
    mask_view.size = Vector2i(800, 600)
    mask_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
    world.add_child(mask_view)
    var mask_rect := ColorRect.new()
    mask_rect.size = Vector2(800, 600)
    var mask_shader := Shader.new()
    mask_shader.code = "shader_type canvas_item; render_mode unshaded; uniform float boundary = 0.5; void fragment() { float seen = step(boundary, UV.x); COLOR = vec4(vec3(seen), 1.0); }"
    var mask_material := ShaderMaterial.new()
    mask_material.shader = mask_shader
    mask_rect.material = mask_material
    mask_view.add_child(mask_rect)
    shader.code = "shader_type canvas_item; uniform sampler2D visibility_mask : filter_linear, repeat_disable; void light() { float visible = texture(visibility_mask, SCREEN_UV).r; LIGHT = vec4(LIGHT_COLOR.rgb * COLOR.rgb * LIGHT_ENERGY * visible, LIGHT_COLOR.a); }"
    var material := ShaderMaterial.new()
    material.shader = shader
    material.set_shader_parameter("visibility_mask", mask_view.get_texture())
    rect.material = material
    world.add_child(rect)
    var gradient := Gradient.new()
    gradient.set_color(0, Color.WHITE)
    gradient.set_color(1, Color.WHITE)
    var texture := GradientTexture2D.new()
    texture.width = 2000
    texture.height = 2000
    texture.gradient = gradient
    var light := PointLight2D.new()
    light.texture = texture
    light.position = Vector2(800, 600)
    light.color = Color(1.0, 0.3, 0.1)
    light.shadow_enabled = true
    world.add_child(light)
    await create_timer(0.2).timeout
    var on := await capture()
    light.enabled = false
    await create_timer(0.2).timeout
    var off := await capture()
    var hidden_on := on.get_pixel(300, 300)
    var hidden_off := off.get_pixel(300, 300)
    var visible_on := on.get_pixel(500, 300)
    var visible_off := off.get_pixel(500, 300)
    print("GPU_PROBE hidden=", hidden_on, " / ", hidden_off, " visible=", visible_on, " / ", visible_off)
    if absf(hidden_on.r - hidden_off.r) > 0.03 or visible_on.r - visible_off.r < 0.05:
        push_error("Light composition failed to preserve ambient or show perceived light")
        quit(1)
        return
    rect.material = null
    light.enabled = true
    await create_timer(0.2).timeout
    var native := await capture()
    var native_visible := native.get_pixel(500, 300)
    print("GPU_PROBE native_visible=", native_visible)
    if absf(native_visible.r - visible_on.r) > 0.03:
        push_error("Custom light shader differs from native visible lighting")
        quit(1)
        return
    rect.material = material
    mask_material.set_shader_parameter("boundary", 0.75)
    await create_timer(0.2).timeout
    var moved_mask := await capture()
    if absf(moved_mask.get_pixel(500, 300).r - visible_off.r) > 0.03:
        push_error("Updated shared mask did not reach the renderer")
        quit(1)
        return
    mask_material.set_shader_parameter("boundary", 0.5)
    var occluder := LightOccluder2D.new()
    var polygon := OccluderPolygon2D.new()
    polygon.polygon = PackedVector2Array([Vector2(0, -160), Vector2(8, -160), Vector2(8, 160), Vector2(0, 160)])
    occluder.occluder = polygon
    occluder.position = Vector2(900, 600)
    world.add_child(occluder)
    light.enabled = true
    await create_timer(0.2).timeout
    var shadow := await capture()
    var blocked := shadow.get_pixel(500, 300)
    print("GPU_PROBE shadow=", blocked)
    if visible_on.r - blocked.r < 0.05:
        push_error("Terrain occluder did not block the light")
        quit(1)
        return
    print("SHARED_LIGHT_GPU_PROBE_OK")
    world.queue_free()
    quit(0)
