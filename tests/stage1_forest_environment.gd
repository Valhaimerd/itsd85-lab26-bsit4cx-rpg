extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var map = load("res://scenes/stages/ancient_forest/Stage1QA.tscn").instantiate()
	root.add_child(map)
	await process_frame
	if not map.has_node("FarForest") or not map.has_node("ForestTrees"):
		push_error("Stage1 forest environment missing")
		quit(1)
		return
	assert(map.get_node("ForestTrees").get_child_count() == 6)
	var tree_columns := [2, 8, 32, 41, 57, 63]
	for index in tree_columns.size():
		var tree: Sprite2D = map.get_node("ForestTrees").get_child(index)
		var bounds := tree.texture.get_image().get_used_rect()
		var root := tree.position + Vector2((bounds.position.x + bounds.size.x / 2.0) * tree.scale.x, (bounds.position.y + bounds.size.y) * tree.scale.y)
		assert(root.is_equal_approx(Vector2((tree_columns[index] + 0.5) * 128, map._solid_surface(tree_columns[index]) + 28)))
	assert(map.get_node("ForestPlants").get_child_count() > 12)
	assert(map.get_node("Terrain").z_index == 4)
	assert(map.get_node("ForestPlants").z_index == 3)
	for plant in map.get_node("ForestPlants").get_children():
		var bounds: Rect2i = plant.texture.get_image().get_used_rect()
		var anchor_x: float = plant.position.x + (bounds.position.x + bounds.size.x / 2.0) * plant.scale.x
		var column := int(floor(anchor_x / 128.0))
		var canvas_bottom: float = plant.position.y + plant.texture.get_height() * plant.scale.y
		assert(is_equal_approx(canvas_bottom, map._solid_surface(column) + 6.0))
		var left := int(floor((plant.position.x + bounds.position.x * plant.scale.x) / 128.0))
		var right := int(floor((plant.position.x + (bounds.position.x + bounds.size.x) * plant.scale.x - 0.01) / 128.0))
		for x in range(left, right + 1):
			for row in map.GRID:
				if row[x] in ["#", "/", "\\"]:
					assert(row[x] == "#")
					break
	var wildlife = map.get_node("AmbientWildlife")
	var flies := 0
	for child in wildlife.get_children():
		if child is AnimatedSprite2D:
			flies += 1
			assert(child.sprite_frames.get_frame_count("default") == 8)
			assert(is_instance_valid(child.get_meta("independent_light")))
	assert(flies == 7)
	var first_fly: AnimatedSprite2D = wildlife.get_child(0)
	var initial_position := first_fly.position
	await create_timer(0.3).timeout
	assert(first_fly.position != initial_position)
	var first_light: PointLight2D = first_fly.get_meta("independent_light")
	assert(first_light.global_position.distance_to(first_fly.global_position) < 2.0)
	assert(first_light.energy >= 0.33 and first_light.energy <= 1.35)
	var near = map.get_node("NearForest")
	var far = map.get_node("FarForest")
	var old_near: float = near.position.x
	var old_far: float = far.position.x
	map.get_node("Camera2D").position.x += 128
	map._process(0.0)
	assert(absf((near.position.x - old_near) - 128 * 0.3) < 0.001)
	assert(absf((far.position.x - old_far) - 128 * 0.8) < 0.001)
	assert(not map.has_node("PerceptionOverlay"))
	assert(not map.has_node("EncounterQA"))
	print("STAGE1_FOREST_ENVIRONMENT_OK")
	map.queue_free()
	quit()
