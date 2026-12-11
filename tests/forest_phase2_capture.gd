extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var is_stage := OS.get_environment("FOREST_STAGE_CAPTURE") == "1"
	var scene_path := "res://scenes/stages/ancient_forest/Stage1QA.tscn" if is_stage else "res://scenes/qa/combat/GameTerrainQA.tscn"
	var scene = load(scene_path).instantiate()
	if not is_stage:
		scene.initial_class = 0
	root.add_child(scene)
	await process_frame
	if is_stage:
		var y := float(OS.get_environment("FOREST_CAMERA_Y")) if OS.has_environment("FOREST_CAMERA_Y") else 1150.0
		scene.get_node("Camera2D").position = Vector2(float(OS.get_environment("FOREST_CAMERA_X")), y)
	else:
		freeze_source(scene)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var path := OS.get_environment("FOREST_CAPTURE_PATH")
	if image.is_empty() or path.is_empty() or image.save_png(path) != OK:
		push_error("Forest render capture failed")
		quit(1)
		return
	print("CAPTURE: ", path)
	scene.queue_free()
	quit()

func freeze_source(scene) -> void:
	var active = scene.active
	active.set_process(false)
	active.set_physics_process(false)
	var wildlife = active.get_node_or_null("AmbientWildlife")
	if wildlife:
		wildlife.visible = false
	var overlay = active.get_node_or_null("PerceptionOverlay")
	if overlay:
		overlay.visible = false
