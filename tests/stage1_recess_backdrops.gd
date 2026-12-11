extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var stage = load("res://scenes/stages/ancient_forest/Stage1QA.tscn").instantiate()
	root.add_child(stage)
	await process_frame
	for path in ["SmallRecessBackWall", "WideHollowBackWall"]:
		if not stage.has_node(path):
			push_error("Missing backdrop: " + path)
			quit(1)
			return
		var backdrop: Node2D = stage.get_node(path)
		assert(backdrop.z_index > stage.near_forest.z_index)
		assert(backdrop.z_index < stage.get_node("ForestTrees").z_index)
		assert(backdrop.get_child_count() > 0)
		assert(not backdrop.material.shader.code.contains("COLOR.a *= smoothstep"))
		for child in backdrop.get_children():
			assert(child is Sprite2D)
			assert(child.use_parent_material)
			assert(child.texture.resource_path.contains("soil_"))
		var old_position := backdrop.global_position
		stage.get_node("Camera2D").position.x += 256
		stage._process(0.0)
		assert(backdrop.global_position == old_position)
	var wide: Node2D = stage.get_node("WideHollowBackWall")
	assert(wide.get_child_count() == 19)
	for child in wide.get_children():
		assert(child.position.y in [1280.0, 1408.0])
	for x in range(44, 55):
		assert(wide.get_children().any(func(child): return child.position == Vector2(x * 128, 1280)))
	for x in range(45, 53):
		assert(wide.get_children().any(func(child): return child.position == Vector2(x * 128, 1408)))
	for x in range(44, 54):
		assert(stage.GRID[10][x] == "=")
		assert(stage.get_node("Terrain/%d_10/CollisionShape2D" % x).one_way_collision)
	assert(stage.GRID[10][54] == "/")
	assert(stage.get_node("Terrain/54_10/CollisionPolygon2D") is CollisionPolygon2D)
	assert(stage.get_node("Terrain/54_10_upper_platform/CollisionShape2D").one_way_collision)
	assert(stage._upper_height(54) == 1280.0)
	print("STAGE1_RECESS_BACKDROPS_OK")
	stage.queue_free()
	quit()
