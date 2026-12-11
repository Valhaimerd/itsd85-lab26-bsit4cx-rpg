extends RefCounted

static func depth_shader() -> Shader:
	var shader := Shader.new()
	shader.code = "shader_type canvas_item; varying vec2 world_pos; void vertex() { world_pos = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy; } void fragment() { float surface = 432.0; if (world_pos.x >= 256.0 && world_pos.x < 384.0) { surface = 432.0 - (world_pos.x - 256.0); } else if (world_pos.x >= 384.0 && world_pos.x < 512.0) { surface = 304.0; } else if (world_pos.x >= 512.0 && world_pos.x < 640.0) { surface = 304.0 + (world_pos.x - 512.0); } float pit_weight = smoothstep(576.0, 640.0, world_pos.x) * (1.0 - smoothstep(896.0, 960.0, world_pos.x)); surface += 128.0 * pit_weight; float fade = smoothstep(96.0, 288.0, world_pos.y - surface); COLOR.rgb *= 1.0 - fade; }"
	return shader

static func upper_shader() -> Shader:
	var shader := Shader.new()
	shader.code = "shader_type canvas_item; render_mode unshaded; varying vec2 world_pos; void vertex() { world_pos = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy; } void fragment() { float rise = min(smoothstep(128.0, 384.0, world_pos.x), 1.0 - smoothstep(512.0, 768.0, world_pos.x)); float surface = 432.0 - 128.0 * rise; float fade = smoothstep(192.0, 1152.0, surface - world_pos.y); COLOR = vec4(0.0, 0.0, 0.0, fade); }"
	return shader

static func edge_shader() -> Shader:
	var shader := Shader.new()
	shader.code = "shader_type canvas_item; render_mode unshaded; varying vec2 world_pos; void vertex() { world_pos = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy; } void fragment() { float vertical = abs(world_pos.y - 432.0); float curve = min(vertical * vertical / 1800.0, 640.0); float left_fade = 1.0 - smoothstep(-640.0 + curve, 128.0 + curve, world_pos.x); float right_fade = smoothstep(3712.0 - curve, 4480.0 - curve, world_pos.x); COLOR = vec4(0.0, 0.0, 0.0, max(left_fade, right_fade)); }"
	return shader


static func add_pit_soil(pit: Node2D, x: int, position: Vector2) -> void:
	var soil := Sprite2D.new()
	soil.texture = load("res://assets/terrain/qa_v2/soil_%d_pixel_test.png" % x) as Texture2D
	soil.centered = false
	soil.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	soil.position = position
	soil.scale = Vector2(2,2)
	soil.modulate = Color(0.48,0.48,0.48,1)
	pit.add_child(soil)

static func add_soil_backing(ground: Node2D, points: PackedVector2Array) -> void:
	var soil_backing := Polygon2D.new()
	soil_backing.name = "HillSoilBacking"
	soil_backing.use_parent_material = true
	soil_backing.polygon = points
	soil_backing.texture = load("res://assets/terrain/qa_v2/soil_0_pixel_test.png") as Texture2D
	soil_backing.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	soil_backing.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	soil_backing.texture_scale = Vector2(2,2)
	ground.add_child(soil_backing)

static func add_ambient(host: Node, color := Color(0.38, 0.40, 0.50, 1.0)) -> void:
	var night := CanvasModulate.new()
	night.name = "NightAmbient"
	night.color = color
	host.add_child(night)

static func light_texture() -> GradientTexture2D:
	var light_gradient := Gradient.new()
	light_gradient.set_color(0, Color(1, 1, 1, 1))
	light_gradient.set_color(1, Color(1, 1, 1, 0))
	light_gradient.add_point(0.20, Color(1, 1, 1, 0.78))
	light_gradient.add_point(0.48, Color(1, 1, 1, 0.34))
	light_gradient.add_point(0.75, Color(1, 1, 1, 0.09))
	var light_texture := GradientTexture2D.new()
	light_texture.width = 256
	light_texture.height = 256
	light_texture.fill = GradientTexture2D.FILL_RADIAL
	light_texture.fill_from = Vector2(0.5, 0.5)
	light_texture.fill_to = Vector2(1.0, 0.5)
	light_texture.gradient = light_gradient
	return light_texture
