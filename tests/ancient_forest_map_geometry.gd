extends SceneTree

func _initialize() -> void:
	if not ResourceLoader.exists("res://scenes/stages/ancient_forest/Stage1QA.tscn"):
		push_error("Ancient Forest map scene missing")
		quit(1)
		return
	var map = load("res://scenes/stages/ancient_forest/Stage1QA.tscn").instantiate()
	root.add_child(map)
	await process_frame
	assert(map.GRID.size() == 16)
	for row in map.GRID:
		assert(row.length() == 64)
	assert(map.get_node("LeftBoundary") is StaticBody2D)
	assert(map.get_node("RightBoundary") is StaticBody2D)
	assert(map.get_node("Camera2D").position == Vector2(4096, 1024))
	assert(map.get_node("Terrain/12_10/CollisionShape2D").one_way_collision)
	assert(not map.get_node("Terrain/0_10/CollisionShape2D").one_way_collision)
	assert(map.get_node("Terrain/24_8/CollisionPolygon2D").polygon == PackedVector2Array([Vector2(0,128), Vector2(128,0), Vector2(128,128)]))
	assert(map.get_node("Terrain/27_8/CollisionPolygon2D").polygon == PackedVector2Array([Vector2(0,0), Vector2(128,128), Vector2(0,128)]))
	assert(map.has_node("NightAmbient"))
	assert(map.has_node("StageEdgeFade"))
	assert(map.has_node("UpperForestFade"))
	assert(map.get_node("TerrainVisuals/0_10") is Sprite2D)
	assert(map.get_node("TerrainVisuals/0_10").global_position == Vector2(0, 1268))
	assert(not map.get_node("Terrain").material.shader.code.contains("texture(TEXTURE"))
	assert(map.get_node("Terrain/24_8/TerrainLightOccluder") is LightOccluder2D)
	print("Ancient Forest geometry checks passed")
	map.queue_free()
	quit()
