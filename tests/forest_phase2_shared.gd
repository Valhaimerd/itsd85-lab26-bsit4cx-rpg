extends SceneTree

func _initialize() -> void:
	if not ResourceLoader.exists("res://scripts/forest_terrain_shared.gd"):
		push_error("Shared terrain implementation missing")
		quit(1)
		return
	var shared = load("res://scripts/forest_terrain_shared.gd")
	for feature in ["depth_shader", "upper_shader", "edge_shader"]:
		var shader: Shader = shared.call(feature)
		assert(shader.code.contains("world_pos"))
	var scene = load("res://scenes/stages/ancient_forest/Stage1QA.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	assert(scene.get_node("Terrain").material.shader.code.contains("world_pos"))
	assert(scene.has_method("_upper_height"))
	assert(scene._upper_height(38) == 9 * 128.0)
	assert(scene._upper_height(12) == 10 * 128.0)
	assert(scene._surface_code().contains("smoothstep(1472.0, 1600.0, world_pos.x)"))
	assert(scene.get_node("StageEdgeFade").material.shader.code.contains("vertical * vertical / 1800.0"))
	print("Shared terrain checks passed")
	scene.queue_free()
	quit()
