extends Node2D

const CELL := 128.0
const SPEED := 480.0
const EDGE_PLATFORM := Vector2i(54, 10)
const SCENARIOS := preload("res://scripts/stages/ancient_forest/stage1_scenarios.gd")
const CHANNEL_LIGHTS := preload("res://scripts/channel_skill_lights.gd")
var scenario_rules: Script = SCENARIOS
var difficulty_tier := 0
var far_forest: Sprite2D
var near_forest: Node2D
var player: Node2D
var player_light_elapsed := 0.0
var perception_overlay: ColorRect
var perception_rays: Image
var perception_ray_texture: ImageTexture
var perception_facing := 1
var perception_expand := 1.0
var perception_delay := 0.0
var camera_pan := Vector2.ZERO
var cinematic_camera := false
var lan_managed := false
var ui_settings_path := preload("res://scripts/ui/ui_settings.gd").DEFAULT_PATH
const CATALOG = preload("res://scripts/character_catalog.gd")
const GRID := [
	"................................................................",
	"................................................................",
	"................................................................",
	"................................................................",
	"................................................................",
	"................................................................",
	"................................................................",
	"................................................................",
	"......................../##\\.........../###\\....................",
	"....................../######\\........=#####=............../####",
	"############=======#################===#####==========/#########",
	"#############...../##################..######\\....../###########",
	"##############\\../##############################################",
	"################################################################",
	"################################################################",
	"################################################################",
]

func get_scenario() -> Dictionary:
	return SCENARIOS.resolve_rules(difficulty_tier, scenario_rules)

func _ready() -> void:
	if OS.has_feature("mobile"):
		preload("res://scripts/terrain_environment_builder.gd").use_mobile_render_resolution(self)
	var scenario := get_scenario()
	preload("res://scripts/forest_terrain_shared.gd").add_ambient(self)
	preload("res://scripts/terrain_perception.gd").configure_adjustments(self, scenario.cone_degrees, scenario.turn_delay)
	$Terrain.z_index = 4
	var terrain_material := ShaderMaterial.new()
	terrain_material.shader = preload("res://scripts/forest_terrain_shared.gd").depth_shader()
	var code := terrain_material.shader.code
	var start := code.find("float surface = 432.0;")
	var finish := code.find("float fade = smoothstep(96.0", start)
	terrain_material.shader.code = code.substr(0, start) + _surface_code() + code.substr(finish)
	$Terrain.material = terrain_material
	var visuals := Node2D.new()
	visuals.name = "TerrainVisuals"
	visuals.z_index = 4
	visuals.material = terrain_material
	add_child(visuals)
	for y in GRID.size():
		for x in GRID[y].length():
			var kind: String = GRID[y][x]
			if kind != ".":
				_add_cell(x, y, kind)
	_add_cell(EDGE_PLATFORM.x, EDGE_PLATFORM.y, "=", "_upper_platform")
	_add_pit_backdrop()
	_add_recess_backdrop("SmallRecessBackWall", [[10, 36, 39], [11, 37, 39]])
	_add_recess_backdrop("WideHollowBackWall", [[10, 44, 55], [11, 45, 53]])
	_add_boundary("LeftBoundary", -8.0)
	_add_boundary("RightBoundary", 64 * CELL + 8.0)
	_add_visual_extensions()
	_add_fades()
	_add_forest()

func _process(delta: float) -> void:
	if not is_instance_valid(player) and not lan_managed:
		var direction := Vector2(
			float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)),
			float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W)))
		$Camera2D.position += direction.normalized() * SPEED * delta
	_refresh_world_view(delta)

func _refresh_world_view(delta: float) -> void:
	if is_instance_valid(player):
		var active_camera: Camera2D = $Camera2D if cinematic_camera else player.get_node("Camera2D")
		if not cinematic_camera:
			$Camera2D.global_position = active_camera.global_position
		player_light_elapsed += delta
		preload("res://scripts/terrain_runtime.gd").update_character_light(player.body, player_light_elapsed)
		camera_pan = player.get_meta("stage_camera_pan", Vector2.ZERO)
		preload("res://scripts/terrain_runtime.gd").update_perception_overlay(self, player.body, active_camera)
	preload("res://scripts/forest_environment_shared.gd").update_background(self)
	preload("res://scripts/forest_environment_shared.gd").update_fireflies(self)

func prepare_presentation() -> void:
	var camera: Camera2D = player.get_node("Camera2D")
	camera.force_update_scroll()
	preload("res://scripts/terrain_perception.gd").update(self, player.body, player.facing, 0.0, true)
	_refresh_world_view(0.0)
	$SharedPerceptionLighting.refresh_mask()
	var match_node := get_node_or_null("LanMatch")
	if is_instance_valid(match_node) and match_node.ready_to_play:
		match_node.update_party_presentation()
	player.get_node("SkillHUD").refresh_presentation()
	player.get_node("EncounterQA").prepare_presentation()
	player.get_node("InGameOverlay").position_player_launcher()

func _physics_process(delta: float) -> void:
	if is_instance_valid(player) and is_instance_valid(perception_overlay):
		preload("res://scripts/terrain_perception.gd").update(self, player.body, player.facing, delta)
		if lan_managed:
			var match_node := get_node_or_null("LanMatch")
			if not is_instance_valid(match_node) or not match_node.ready_to_play:
				return
			match_node.update_party_presentation()
			if match_node.host and match_node.active and not cinematic_camera:
				for actor in match_node.actors.values():
					CHANNEL_LIGHTS.update(actor)
		elif not cinematic_camera:
			CHANNEL_LIGHTS.update(player)

func activate_character(index: int) -> bool:
	if not CATALOG.has_index(index) or is_instance_valid(player):
		return false
	return is_instance_valid(create_party_actor(index, true))

func create_party_actor(index: int, local: bool, match_node: Node = null, seat := 1, replica := false) -> Node2D:
	if not CATALOG.has_index(index) or (local and is_instance_valid(player)):
		return null
	var script = load(CATALOG.actor_path(index))
	if script == null:
		return null
	var actor = script.new()
	if match_node:
		actor.name = "Player%d" % seat
		actor.lan_match = match_node
		actor.lan_replica = replica
	actor.stage_character_index = index
	actor.set_meta("projectile_terrain_root", weakref(self))
	var camera := Camera2D.new()
	camera.name = "Camera2D"
	camera.enabled = local
	actor.add_child(camera)
	add_child(actor)
	if not is_instance_valid(actor.body) or not is_instance_valid(actor.current):
		actor.queue_free()
		return null
	if replica:
		actor.process_mode = Node.PROCESS_MODE_DISABLED
		actor.current.pause()
		actor.current.set_meta("lan_replica", true)
		actor.body.collision_layer = 0
		actor.body.collision_mask = 0
	preload("res://scripts/terrain_environment_builder.gd").add_character_light(actor.body)
	actor.body.z_as_relative = false
	actor.body.z_index = 1
	if not replica:
		actor.add_to_group("wolf_target_actors")
		for spec in [["MossRoot", "monster_qa_player_root.gd"], ["TrollKnockback", "monster_troll_knockback.gd"], ["MonsterQASlow", "monster_qa_player_slow.gd"], ["MonsterQAPoison", "monster_qa_player_poison.gd"], ["MonsterQAStun", "monster_qa_player_stun.gd"]]:
			var component = load("res://scripts/" + spec[1]).new()
			component.name = spec[0]
			actor.add_child(component)
		if not actor.has_method("_advance_fire_status"):
			var driver = preload("res://scripts/game_terrain_status_driver.gd").new()
			driver.name = "GameTerrainStatusDriver"
			driver.player = actor
			actor.add_child(driver)
	actor.body.global_position = Vector2(960 + (seat - 1) * 70, 1280)
	actor.body.velocity = Vector2.ZERO
	if not local:
		return actor
	var hud_script = load(CATALOG.hud_path(index))
	if hud_script == null:
		actor.queue_free()
		return null
	player = actor
	set_meta("stage_perception_targets", true)
	preload("res://scripts/terrain_environment_builder.gd").setup_perception(self, self, get_scenario().outside_darkening)
	var hud = hud_script.new()
	hud.name = "SkillHUD"
	actor.add_child(hud)
	var menu = preload("res://scenes/ui/in_game/InGameOverlay.tscn").instantiate()
	menu.name = "InGameOverlay"
	menu.settings_path = ui_settings_path
	actor.add_child(menu)
	var encounter = preload("res://scripts/ui/warrior_encounter_qa.gd").new()
	encounter.name = "EncounterQA"
	encounter.presentation_only = true
	actor.add_child(encounter)
	menu.bind_player_hud(hud, encounter)
	camera.global_position = Vector2(clampf(actor.body.global_position.x, 640.0, 7552.0), actor._camera_base_y())
	$Camera2D.enabled = false
	camera.make_current()
	return actor

func _solid_surface(x: int) -> float:
	for y in GRID.size():
		var kind: String = GRID[y][x]
		if kind in ["#", "/", "\\"]:
			return y * CELL + (CELL / 2.0 if kind in ["/", "\\"] else 0.0)
	return 1280.0

func _root_sprite(sprite: Sprite2D, x: int, ground_offset: float, use_canvas_bottom: bool = false) -> void:
	var image := sprite.texture.get_image()
	var bounds := image.get_used_rect() if image != null else Rect2i(Vector2i.ZERO, Vector2i(sprite.texture.get_size()))
	var bottom := sprite.texture.get_height() if use_canvas_bottom else bounds.position.y + bounds.size.y
	var root := Vector2((bounds.position.x + bounds.size.x / 2.0) * sprite.scale.x, bottom * sprite.scale.y)
	sprite.position = Vector2((x + 0.5) * CELL, _solid_surface(x) + ground_offset) - root

func _add_forest() -> void:
	var forest := preload("res://scripts/forest_environment_shared.gd")
	forest.add_background(self, OS.has_feature("mobile"), -6, 10)
	# The original QA ground is at y=432; the left stage floor is at y=1280.
	far_forest.position.y += 848
	near_forest.position.y += 848
	# Extend the far image's last pixel row behind lower recesses; terrain darkness hides it below ground.
	var far_texture := load("res://assets/terrain/qa_v2/far_forest_v1_pixel_test.png") as Texture2D
	var far_extension := Sprite2D.new()
	far_extension.name = "LowerCoverage"
	far_extension.texture = far_texture
	far_extension.centered = false
	far_extension.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	far_extension.region_enabled = true
	far_extension.region_rect = Rect2(0, far_texture.get_height() - 1, far_texture.get_width(), 1)
	far_extension.position.y = far_texture.get_height()
	far_extension.scale.y = 700
	far_forest.add_child(far_extension)
	forest.update_background(self)
	var trees := Node2D.new()
	trees.name = "ForestTrees"
	trees.z_index = -2
	add_child(trees)
	var tree_material: ShaderMaterial = forest.tree_material()
	var tree_placements := [[2, 0], [8, 1], [32, 0], [41, 1], [57, 3], [63, 0]]
	for entry in tree_placements:
		var tree: Sprite2D = forest.add_tree(trees, entry[1], Vector2.ZERO, tree_material)
		_root_sprite(tree, entry[0], 28.0)
	var plants := Node2D.new()
	plants.name = "ForestPlants"
	plants.z_index = 3
	add_child(plants)
	var placements := [
		["ferns", 4, 0], ["grass", 5, 0], ["ferns", 6, 1], ["shrubs", 10, 0],
		["ferns", 11, 2], ["mushrooms", 15, 0], ["mushrooms", 16, 1], ["ferns", 20, 0],
		["grass", 21, 1], ["ferns", 25, 1], ["grass", 26, 2], ["ferns", 31, 2],
		["grass", 32, 0], ["grass", 33, 1], ["shrubs", 35, 1], ["ferns", 36, 0],
		["ferns", 46, 1], ["mushrooms", 48, 2], ["ferns", 49, 2], ["grass", 50, 2],
		["grass", 56, 0], ["grass", 55, 1], ["shrubs", 61, 2],
	]
	for entry in placements:
		var plant: Sprite2D = forest.create_plant(entry[0], entry[2])
		if plant:
			plant.scale *= 0.7
			_root_sprite(plant, entry[1], 6.0, true)
			plants.add_child(plant)
	var wildlife := Node2D.new()
	wildlife.name = "AmbientWildlife"
	wildlife.z_index = -1
	add_child(wildlife)
	var frames: SpriteFrames = forest.firefly_frames()
	var light_texture: Texture2D = preload("res://scripts/forest_terrain_shared.gd").light_texture()
	var fly_columns := [5, 15, 25, 33, 41, 48, 58]
	for i in fly_columns.size():
		var x: int = fly_columns[i]
		var height := 2.0 if x == 5 else 1.5
		var pos := Vector2((x + 0.5) * CELL, _upper_height(x) - height * CELL)
		forest.add_firefly(self, wildlife, frames, light_texture, i, pos)

func _add_cell(x: int, y: int, kind: String, suffix: String = "") -> void:
	var body := StaticBody2D.new()
	body.name = "%d_%d%s" % [x, y, suffix]
	if kind == "=":
		body.add_to_group("qa_drop_platform")
	else:
		body.collision_layer |= 1 << 19
	body.position = Vector2(x, y) * CELL
	body.use_parent_material = true
	$Terrain.add_child(body)
	var points := PackedVector2Array([Vector2.ZERO, Vector2(CELL, 0), Vector2(CELL, CELL), Vector2(0, CELL)])
	if kind == "/":
		points = PackedVector2Array([Vector2(0, CELL), Vector2(CELL, 0), Vector2(CELL, CELL)])
	elif kind == "\\":
		points = PackedVector2Array([Vector2.ZERO, Vector2(CELL, CELL), Vector2(0, CELL)])
	if kind == "/" or kind == "\\":
		var polygon := CollisionPolygon2D.new()
		polygon.name = "CollisionPolygon2D"
		polygon.polygon = points
		body.add_child(polygon)
		preload("res://scripts/forest_terrain_shared.gd").add_soil_backing(body, points)
	else:
		var collision := CollisionShape2D.new()
		collision.name = "CollisionShape2D"
		var shape := RectangleShape2D.new()
		shape.size = Vector2(CELL, 8.0 if kind == "=" else CELL)
		collision.shape = shape
		collision.position = Vector2(CELL / 2, 4.0 if kind == "=" else CELL / 2)
		collision.one_way_collision = kind == "="
		body.add_child(collision)
		if kind == "=":
			points = PackedVector2Array([Vector2.ZERO, Vector2(CELL, 0), Vector2(CELL, 8), Vector2(0, 8)])
	if kind != "=":
		var occluder := LightOccluder2D.new()
		occluder.name = "TerrainLightOccluder"
		var occlusion := OccluderPolygon2D.new()
		occlusion.polygon = points
		occluder.occluder = occlusion
		body.add_child(occluder)
	var surface_y := y
	for row in range(y + 1):
		if GRID[row][x] in ["#", "/", "\\"]:
			surface_y = row
			break
	var texture_name := "soil_%d" % ((x + y) % 2)
	if kind == "=":
		texture_name = "platform_1"
	elif kind == "/":
		texture_name = "slope_0_v5"
	elif kind == "\\":
		texture_name = "slope_1_v5"
	elif y == surface_y:
		texture_name = "flat_%d" % (x % 3)
	var offset := Vector2(0, -12 if kind == "=" or kind == "/" or kind == "\\" or y == surface_y else 0)
	var visuals := get_node("TerrainVisuals")
	var before := visuals.get_child_count()
	preload("res://scripts/terrain_environment_builder.gd").tile(visuals, visuals, texture_name, Vector2(x, y) * CELL + offset, kind == "=" or (kind == "#" and y == surface_y))
	if visuals.get_child_count() > before:
		visuals.get_child(before).name = "%d_%d%s" % [x, y, suffix]

func _surface_code() -> String:
	var code := "float surface = 1280.0; "
	var edges: Array[Vector2] = []
	for x in GRID[0].length():
		for y in GRID.size():
			var kind: String = GRID[y][x]
			if kind in ["#", "/", "\\"]:
				var surface := "%.1f" % (y * CELL)
				if kind == "/":
					surface += " + 128.0 - (world_pos.x - %.1f)" % (x * CELL)
				elif kind == "\\":
					surface += " + (world_pos.x - %.1f)" % (x * CELL)
				code += "if (world_pos.x >= %.1f && world_pos.x < %.1f) { surface = %s; } " % [x * CELL, (x + 1) * CELL, surface]
				var left := y * CELL + (CELL if kind == "/" else 0.0)
				var right := y * CELL + (CELL if kind == "\\" else 0.0)
				edges.append(Vector2(left, right))
				break
	for x in range(1, edges.size()):
		var previous := edges[x - 1].y
		var next := edges[x].x
		if not is_equal_approx(previous, next):
			var boundary := x * CELL
			code += "if (world_pos.x >= %.1f && world_pos.x < %.1f) { surface = mix(%.1f, %.1f, smoothstep(%.1f, %.1f, world_pos.x)); } " % [boundary - CELL / 2, boundary + CELL / 2, previous, next, boundary - CELL / 2, boundary + CELL / 2]
	code += "if (world_pos.x >= 8192.0) { surface = %.1f; } " % edges[-1].y
	return code

func _upper_height(x: int) -> float:
	if x == EDGE_PLATFORM.x:
		return EDGE_PLATFORM.y * CELL
	for y in GRID.size():
		var kind: String = GRID[y][x]
		if kind in ["#", "/", "\\", "="]:
			return y * CELL + (CELL / 2.0 if kind in ["/", "\\"] else 0.0)
	return 1280.0

func _upper_surface_code() -> String:
	var heights: Array[float] = []
	for x in range(64):
		heights.append(_upper_height(x))
	var code := "float surface = %.1f; " % heights[0]
	for x in range(63):
		if heights[x] != heights[x + 1]:
			code += "surface += %.1f * smoothstep(%.1f, %.1f, world_pos.x); " % [heights[x + 1] - heights[x], (x + 0.5) * CELL, (x + 1.5) * CELL]
	return code

func _add_pit_backdrop() -> void:
	var pit := Node2D.new()
	pit.name = "PitBackWall"
	pit.z_index = -1
	pit.material = $Terrain.material
	add_child(pit)
	for x in range(12, 19):
		for y in range(10, 13):
			if GRID[y][x] in [".", "=", "/", "\\"]:
				preload("res://scripts/forest_terrain_shared.gd").add_pit_soil(pit, x % 2, Vector2(x * CELL, y * CELL))
				pit.get_child(-1).use_parent_material = true

func _add_recess_backdrop(backdrop_name: String, rows: Array) -> void:
	var backdrop := Node2D.new()
	backdrop.name = backdrop_name
	backdrop.z_index = -3
	backdrop.material = $Terrain.material
	add_child(backdrop)
	for row in rows:
		var y: int = row[0]
		for x in range(row[1], row[2]):
			preload("res://scripts/forest_terrain_shared.gd").add_pit_soil(backdrop, (x + y) % 2, Vector2(x * CELL, y * CELL))
			backdrop.get_child(-1).use_parent_material = true

func _add_visual_extensions() -> void:
	var extension := Node2D.new()
	extension.name = "VisualExtensions"
	extension.z_index = 4
	extension.material = $Terrain.material
	add_child(extension)
	for x in range(-16, 80):
		if x >= 0 and x < 64:
			continue
		var source_x := 0 if x < 0 else 63
		for y in GRID.size():
			var source := $TerrainVisuals.get_node_or_null("%d_%d" % [source_x, y])
			if source:
				var copy := source.duplicate() as Sprite2D
				copy.position.x += (x - source_x) * CELL
				extension.add_child(copy)

func _add_fades() -> void:
	var edge := ColorRect.new()
	edge.name = "StageEdgeFade"
	edge.position = Vector2(-4096, -4096)
	edge.size = Vector2(16384, 12288)
	edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	edge.z_index = 10
	var shader := preload("res://scripts/forest_terrain_shared.gd").edge_shader()
	shader.code = shader.code.replace("world_pos.y - 432.0", "world_pos.y - 1280.0").replace("-640.0 + curve", "-256.0 + curve").replace("128.0 + curve", "512.0 + curve").replace("3712.0 - curve", "7680.0 - curve").replace("4480.0 - curve", "8448.0 - curve")
	var edge_material := ShaderMaterial.new()
	edge_material.shader = shader
	edge.material = edge_material
	add_child(edge)
	var upper := ColorRect.new()
	upper.name = "UpperForestFade"
	upper.position = Vector2(-4096, -4096)
	upper.size = Vector2(16384, 5376)
	upper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	upper.z_index = 9
	var upper_shader := preload("res://scripts/forest_terrain_shared.gd").upper_shader()
	var upper_code := upper_shader.code
	var contour_start := upper_code.find("float rise =")
	var contour_end := upper_code.find("float fade =", contour_start)
	upper_shader.code = upper_code.substr(0, contour_start) + _upper_surface_code() + upper_code.substr(contour_end)
	var upper_material := ShaderMaterial.new()
	upper_material.shader = upper_shader
	upper.material = upper_material
	add_child(upper)

func _add_boundary(boundary_name: String, x: float) -> void:
	var boundary := StaticBody2D.new()
	boundary.name = boundary_name
	boundary.position = Vector2(x, 8 * CELL)
	var shape := RectangleShape2D.new()
	shape.size = Vector2(16, 8192)
	var collision := CollisionShape2D.new()
	collision.shape = shape
	boundary.add_child(collision)
	add_child(boundary)
