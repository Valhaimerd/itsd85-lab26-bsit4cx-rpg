extends RefCounted

static func build(host) -> void:
	var mobile := OS.has_feature("mobile")
	if mobile:
		use_mobile_render_resolution(host)
	var body: CharacterBody2D = host.body
	var encounter := preload("res://scripts/ui/warrior_encounter_qa.gd").new()
	encounter.name = "EncounterQA"
	host.add_child(encounter)
	var menu := preload("res://scenes/ui/in_game/InGameOverlay.tscn").instantiate()
	menu.name = "InGameOverlayQA"
	host.add_child(menu)
	menu.bind_player_hud(host.get_node("SkillHUD"), encounter)
	preload("res://scripts/qa_terrain_geometry.gd").configure_fixture(host)
	host.get_node("TestEnemy").visible = true
	host.get_node("TestEnemy").set_deferred("monitorable", false)
	host.get_node("TestEnemy").position = Vector2(1400, 432)
	host.get_node("TestEnemy").show_placeholder = false
	host.get_node("TestEnemy").queue_redraw()
	var wolf_frames := SpriteFrames.new()
	wolf_frames.set_animation_speed("default", 1000.0 / 150.0)
	var wolf_texture := load("res://assets/monsters/forest_qa/wolf_idle_aligned_v2.png") as Texture2D
	for i in range(6):
		var wolf_frame := AtlasTexture.new()
		wolf_frame.atlas = wolf_texture
		wolf_frame.region = Rect2(i * 128, 0, 128, 128)
		wolf_frames.add_frame("default", wolf_frame)
	var wolf := AnimatedSprite2D.new()
	wolf.name = "Wolf"
	wolf.sprite_frames = wolf_frames
	wolf.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	wolf.scale = Vector2.ONE * (2.0 * 34.5 / 55.5)
	wolf.position.y = -36.0 * (2.0 * 34.5 / 55.5)
	host.get_node("TestEnemy").add_child(wolf)
	wolf.play("default")
	host.get_node("TestAlly").visible = true
	host.get_node("TestAlly").position = Vector2(1100, 432)
	host.get_node("SoftPlatform/Surface").visible = false
	body.position = preload("res://scripts/qa_terrain_geometry.gd").SPAWN
	body.velocity = Vector2.ZERO
	preload("res://scripts/forest_terrain_shared.gd").add_ambient(host)
	add_character_light(body)
	var light_texture := preload("res://scripts/forest_terrain_shared.gd").light_texture()
	var forest := preload("res://scripts/forest_environment_shared.gd")
	forest.add_background(host, mobile)
	var trees := Node2D.new()
	trees.name = "ForestTrees"
	trees.z_index = -2
	var tree_material: ShaderMaterial = forest.tree_material()
	host.add_child(trees)
	for i in range(4):
		forest.add_tree(trees, i, Vector2(900 + i * 700, -492), tree_material)
	var plants := Node2D.new()
	plants.name = "ForestPlants"
	plants.z_index = -1
	host.add_child(plants)
	for kind_index in range(4):
		var kind: String = ["ferns", "grass", "mushrooms", "shrubs"][kind_index]
		for variant in range(3):
			var plant: Sprite2D = forest.create_plant(kind, variant)
			if plant == null:
				continue
			plant.position = Vector2(920 + (kind_index * 3 + variant) * 230, 438 - plant.texture.get_height() * plant.scale.y)
			plants.add_child(plant)
	var wildlife := Node2D.new()
	wildlife.name = "AmbientWildlife"
	wildlife.z_index = -1
	host.add_child(wildlife)
	var fly_frames: SpriteFrames = forest.firefly_frames()
	for i in range(5):
		forest.add_firefly(host, wildlife, fly_frames, light_texture, i, Vector2(1000 + i * 430, 285 - (i % 3) * 35))
	var pit := Node2D.new()
	pit.name = "PitBackWall"
	pit.z_index = -1
	host.add_child(pit)
	for x in range(2):
		preload("res://scripts/forest_terrain_shared.gd").add_pit_soil(pit, x, Vector2(640+x*128,432))
	var ground := StaticBody2D.new()
	ground.name = "TerrainVisuals"
	ground.collision_layer |= 1 << 19
	ground.z_index = 1
	var depth_shader := preload("res://scripts/forest_terrain_shared.gd").depth_shader()
	var depth_material := ShaderMaterial.new()
	depth_material.shader = depth_shader
	ground.material = depth_material
	pit.material = depth_material
	for wall in pit.get_children():
		wall.use_parent_material = true
	host.add_child(ground)
	var black_below := Polygon2D.new()
	black_below.name = "DeepBlackExtension"
	black_below.color = Color.BLACK
	black_below.polygon = PackedVector2Array([Vector2(-2048, 944), Vector2(5888, 944), Vector2(5888, 5040), Vector2(-2048, 5040)])
	black_below.z_index = -2
	host.add_child(black_below)
	var upper_fade := ColorRect.new()
	upper_fade.name = "UpperForestFade"
	upper_fade.position = Vector2(-2048, -4096)
	upper_fade.size = Vector2(7936, 4528)
	upper_fade.z_index = 2
	upper_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var upper_shader := preload("res://scripts/forest_terrain_shared.gd").upper_shader()
	var upper_material := ShaderMaterial.new()
	upper_material.shader = upper_shader
	upper_fade.material = upper_material
	host.add_child(upper_fade)
	preload("res://scripts/qa_terrain_geometry.gd").add_collision(ground)
	preload("res://scripts/forest_terrain_shared.gd").add_soil_backing(ground, PackedVector2Array([Vector2(256,436), Vector2(384,304), Vector2(512,304), Vector2(640,436)]))
	for x in range(-18,48):
		var surface_y := 560 if x in [5,6] else 432
		if x in [2,3,4]:
			tile(host, ground, "soil_%d" % posmod(x, 2), Vector2(x*host.CELL, surface_y), false)
		else:
			tile(host, ground, "flat_%d" % posmod(x, 3), Vector2(x*host.CELL, surface_y-12), true)
		var first_row := 2 if x in [5,6] else 1
		for row in range(first_row, 4):
			tile(host, ground, "soil_%d" % posmod(x + row, 2), Vector2(x*host.CELL, 432+row*host.CELL), false)
	tile(host, ground, "slope_0_v5", Vector2(256,292), false)
	tile(host, ground, "flat_1", Vector2(384,292), true)
	tile(host, ground, "slope_1_v5", Vector2(512,292), false)
	tile(host, ground, "platform_0", Vector2(640,420), true)
	tile(host, ground, "platform_2", Vector2(768,420), true)
	var edge_fade := ColorRect.new()
	edge_fade.name = "StageEdgeFade"
	edge_fade.position = Vector2(-2048, -4096)
	edge_fade.size = Vector2(7936, 9216)
	edge_fade.z_index = 2
	edge_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var edge_shader := preload("res://scripts/forest_terrain_shared.gd").edge_shader()
	var edge_material := ShaderMaterial.new()
	edge_material.shader = edge_shader
	edge_fade.material = edge_material
	host.add_child(edge_fade)
	setup_perception(host)

static func add_character_light(body: CharacterBody2D) -> void:
	var player_light := PointLight2D.new()
	player_light.name = "CharacterLight"
	player_light.texture = preload("res://scripts/forest_terrain_shared.gd").light_texture()
	player_light.color = Color(1, 1, 1)
	player_light.energy = 0.63
	player_light.shadow_enabled = true
	player_light.range_item_cull_mask = preload("res://scripts/world_light_layers.gd").ALL
	player_light.texture_scale = 1.4
	player_light.position = Vector2(0, -42)
	body.add_child(player_light)

static func setup_perception(host, scene_root: Node = null, outside_darkening := 0.0) -> void:
	host.perception_overlay = ColorRect.new()
	host.perception_overlay.name = "PerceptionOverlay"
	host.perception_overlay.z_index = 3
	host.perception_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var perception_shader := Shader.new()
	host.perception_rays = Image.create(128, 1, false, Image.FORMAT_RGBA8)
	host.perception_rays.fill(Color.WHITE)
	host.perception_ray_texture = ImageTexture.create_from_image(host.perception_rays)
	perception_shader.code = "shader_type canvas_item; uniform sampler2D ray_distances : filter_nearest, repeat_disable; uniform vec2 viewer; uniform vec2 area_origin; uniform vec2 area_size; uniform float facing_dir = 1.0; uniform float cone_edge = 0.342; uniform float forward_enabled = 1.0; uniform bool both_directions = false; uniform float view_range = 1024.0; void fragment() { vec2 d = area_origin + UV * area_size - viewer; float dist = length(d); float near_view = 1.0 - smoothstep(50.0, 90.0, dist); float edge = cone_edge; float angle = (both_directions ? abs(d.x) : d.x * facing_dir) / max(dist, 0.001); float forward = smoothstep(edge - 0.10, edge + 0.10, angle); float angle_uv = (atan(d.y, d.x) + 3.14159265) / 6.28318530; float unblocked = 0.0; for (int i = -3; i <= 3; i++) { float u = fract(angle_uv + float(i) / 128.0); float ray_length = texture(ray_distances, vec2(u, 0.5)).r * 4096.0; unblocked += 1.0 - smoothstep(ray_length - 32.0, ray_length + 32.0, dist); } unblocked /= 7.0; float in_range = 1.0 - smoothstep(view_range - 80.0, view_range, dist); float seen = max(near_view, forward * in_range * (both_directions ? 1.0 : forward_enabled)) * unblocked; COLOR = vec4(0.015, 0.02, 0.035, (1.0 - seen) * 0.18); }"
	perception_shader.code = perception_shader.code.replace("uniform vec2 viewer;", "uniform float near_inner; uniform float near_outer; uniform vec2 viewer;").replace("smoothstep(50.0, 90.0, dist)", "smoothstep(near_inner, near_outer, dist)")
	var perception_material := ShaderMaterial.new()
	perception_material.shader = perception_shader
	perception_material.set_shader_parameter("ray_distances", host.perception_ray_texture)
	var perception_settings := preload("res://scripts/terrain_perception.gd")
	perception_material.set_shader_parameter("near_inner", perception_settings.NEAR_INNER)
	perception_material.set_shader_parameter("near_outer", perception_settings.NEAR_OUTER)
	host.perception_overlay.material = perception_material
	host.add_child(host.perception_overlay)
	var lighting := preload("res://scripts/shared_perception_lighting.gd").new()
	lighting.name = "SharedPerceptionLighting"
	lighting.host = host
	lighting.scene_root = scene_root
	host.add_child(lighting)
	if outside_darkening > 0.0:
		lighting.add_outside_darkening(outside_darkening)
	var projectiles := preload("res://scripts/projectile_perception.gd").new()
	projectiles.name = "ProjectilePerception"
	projectiles.host = host
	host.add_child(projectiles)

static func use_mobile_render_resolution(host: Node) -> void:
	var window: Window = host.get_window()
	var previous_mode := window.content_scale_mode
	window.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
	host.tree_exiting.connect(func():
		if is_instance_valid(window):
			window.content_scale_mode = previous_mode
	)



static func add_background_sections(parent: Node, texture: Texture2D, section_width: int, section_scale: Vector2, origin: Vector2) -> void:
	preload("res://scripts/forest_environment_shared.gd").add_background_sections(parent, texture, section_width, section_scale, origin)

static func tile(host: Node2D, parent: Node, tile_name: String, pos: Vector2, overlay: bool) -> void:
	var texture := load("res://assets/terrain/qa_v2/" + tile_name + "_pixel_test.png") as Texture2D
	if texture == null:
		push_error("Missing QA terrain crop: " + tile_name)
		return
	var sprite := Sprite2D.new()
	sprite.texture = texture
	sprite.use_parent_material = true
	sprite.centered = false
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.scale = Vector2(2,2)
	sprite.position = pos
	parent.add_child(sprite)
	if overlay:
		var grass := Sprite2D.new()
		grass.texture = texture
		grass.centered = false
		grass.region_enabled = true
		grass.region_rect = Rect2(0,0,64,6)
		grass.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		grass.position = pos
		grass.scale = Vector2(2,2)
		grass.z_index = 1
		host.add_child(grass)
