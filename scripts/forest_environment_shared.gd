extends RefCounted

static func add_background(host, mobile: bool, first: int = -3, last: int = 7) -> void:
	host.far_forest = Sprite2D.new()
	host.far_forest.name = "FarForest"
	host.far_forest.z_index = -10
	host.far_forest.centered = false
	host.far_forest.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	host.far_forest.texture = load("res://assets/terrain/qa_v2/far_forest_v1_pixel_test.png") as Texture2D
	if mobile:
		var far_texture: Texture2D = host.far_forest.texture
		host.far_forest.texture = null
		add_background_sections(host.far_forest, far_texture, 256, Vector2.ONE, Vector2.ZERO)
	host.far_forest.scale = Vector2(2, 2)
	host.far_forest.position = Vector2(-640, -836)
	host.add_child(host.far_forest)
	host.near_forest = Node2D.new()
	host.near_forest.name = "NearForest"
	host.near_forest.z_index = -5
	host.add_child(host.near_forest)
	var forest_textures: Array[Texture2D] = []
	for filename in ["near_forest_v2_pixel_test.png", "near_forest_variant2_pixel_test.png"]:
		forest_textures.append(load("res://assets/terrain/qa_v2/" + filename) as Texture2D)
	for x in range(first, last):
		if mobile:
			add_background_sections(host.near_forest, forest_textures[posmod(x, 2)], 128, Vector2(2, 2), Vector2(x*2048, -432))
		else:
			var forest := Sprite2D.new()
			forest.texture = forest_textures[posmod(x, 2)]
			forest.centered = false
			forest.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			forest.scale = Vector2(2,2)
			forest.position = Vector2(x*2048,-432)
			host.near_forest.add_child(forest)

static func tree_material() -> ShaderMaterial:
	var tree_shader := Shader.new()
	tree_shader.code = "shader_type canvas_item; void fragment() { vec4 c = COLOR; float gray = dot(c.rgb, vec3(0.299, 0.587, 0.114)); c.rgb = mix(vec3(gray), c.rgb, 1.16); COLOR = c; }"
	var material := ShaderMaterial.new()
	material.shader = tree_shader
	return material

static func add_tree(trees: Node2D, variant: int, position: Vector2, material: ShaderMaterial) -> Sprite2D:
	var tree := Sprite2D.new()
	tree.texture = load("res://assets/terrain/qa_v2/forest_tree_v5_%d_pixel_more.png" % variant) as Texture2D
	tree.centered = false
	tree.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tree.material = material
	tree.modulate = Color(1.12, 1.12, 1.12, 1.0)
	tree.scale = Vector2(1.4, 1.4)
	tree.position = position
	trees.add_child(tree)
	return tree

static func create_plant(kind: String, variant: int) -> Sprite2D:
	var plant := Sprite2D.new()
	var suffix := "_pixel_test.png" if kind == "mushrooms" else "_qa.png"
	plant.texture = load("res://assets/terrain/qa_v2/forest_%s_%d%s" % [kind, variant, suffix]) as Texture2D
	if plant.texture == null:
		push_error("Missing forest plant texture: %s %d" % [kind, variant])
		plant.free()
		return null
	plant.centered = false
	plant.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var plant_scale := 2.0 if kind == "mushrooms" else 3.0
	plant.scale = Vector2.ONE * plant_scale
	return plant

static func firefly_frames() -> SpriteFrames:
	var fly_texture := load("res://assets/terrain/qa_v2/firefly_qa.png") as Texture2D
	var frames := SpriteFrames.new()
	frames.set_animation_speed("default", 4.0)
	for frame_index in range(8):
		var region := AtlasTexture.new()
		region.atlas = fly_texture
		region.region = Rect2(frame_index * 32, 0, 32, 80)
		frames.add_frame("default", region)
	return frames

static func add_firefly(host: Node, wildlife: Node2D, frames: SpriteFrames, light_texture: Texture2D, index: int, position: Vector2) -> void:
	var fly := AnimatedSprite2D.new()
	fly.sprite_frames = frames
	fly.z_as_relative = false
	fly.z_index = 4
	fly.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	fly.scale = Vector2(0.7, 0.7)
	fly.position = position
	wildlife.add_child(fly)
	var firefly_light := PointLight2D.new()
	firefly_light.name = "FireflyLight"
	firefly_light.texture = light_texture
	firefly_light.color = Color(1.0, 0.92, 0.18)
	firefly_light.texture_scale = 1.6
	firefly_light.energy = 0.33
	firefly_light.shadow_enabled = true
	firefly_light.range_item_cull_mask = preload("res://scripts/world_light_layers.gd").ALL
	wildlife.add_child(firefly_light)
	firefly_light.global_position = fly.global_position
	fly.set_meta("independent_light", firefly_light)
	fly.play("default")
	fly.frame = (index * 3) % 8
	var origin := fly.position
	var drift: Tween = host.create_tween().set_loops()
	drift.tween_property(fly, "position", origin + Vector2(20, -15), 2.5 + index * 0.3)
	drift.tween_property(fly, "position", origin, 2.5 + index * 0.3)

static func update_fireflies(host: Node) -> void:
	if host.has_node("AmbientWildlife"):
		for fly in host.get_node("AmbientWildlife").get_children():
			if fly is AnimatedSprite2D:
				var pulse_phase: float = (float(fly.frame) + fly.frame_progress) / 8.0
				var pulse: float = 0.5 - 0.5 * cos(TAU * pulse_phase)
				var firefly_light: PointLight2D = fly.get_meta("independent_light")
				if is_instance_valid(firefly_light):
					firefly_light.global_position = fly.global_position
					firefly_light.energy = lerpf(0.22, 0.90, pulse) * 1.5

static func add_background_sections(parent: Node, texture: Texture2D, section_width: int, section_scale: Vector2, origin: Vector2) -> void:
	for offset in range(0, texture.get_width(), section_width):
		var piece := Sprite2D.new()
		piece.centered = false
		piece.texture = texture
		piece.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		piece.region_enabled = true
		piece.region_rect = Rect2(offset, 0, mini(section_width, texture.get_width() - offset), texture.get_height())
		piece.scale = section_scale
		piece.position = origin + Vector2(offset * section_scale.x, 0)
		parent.add_child(piece)


static func update_background(host: Node2D) -> void:
	var half_width: float = minf(host.get_viewport_rect().size.x / (2.0 * host.get_node("Camera2D").zoom.x), 2304.0)
	if is_instance_valid(host.far_forest):
		host.far_forest.position.x = -640.0 + (host.get_node("Camera2D").position.x - (-384.0 + half_width)) * 0.80
	if is_instance_valid(host.near_forest):
		host.near_forest.position.x = (host.get_node("Camera2D").position.x - (-384.0 + half_width)) * 0.3
