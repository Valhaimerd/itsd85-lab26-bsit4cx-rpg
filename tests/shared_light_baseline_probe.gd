extends SceneTree

func _initialize() -> void:
    run.call_deferred()

func sample(label: String) -> void:
    var times: Array[float] = []
    var start := Time.get_ticks_usec()
    for i in range(180):
        await process_frame
        var now := Time.get_ticks_usec()
        if i >= 30:
            times.append(float(now - start) / 1000.0)
        start = now
    times.sort()
    print("LIGHT_BASELINE ", label, " n=", times.size(), " median_ms=", times[times.size() / 2], " p95_ms=", times[int(times.size() * 0.95)], " p99_ms=", times[int(times.size() * 0.99)])

func run() -> void:
    var scene = load("res://scenes/qa/characters/ClassTerrainQA.tscn").instantiate()
    scene.initial_class = 0
    root.add_child(scene)
    await create_timer(0.5).timeout
    print("LIGHT_BASELINE shared_mask_count=", scene.find_children("SharedPerceptionLighting", "Node", true, false).size(), " renderer=", RenderingServer.get_video_adapter_name(), " viewport=", root.size)
    await sample("shared_mask")
    scene.switch_class(5)
    scene.active.transition = "rogue_fire_fan"
    scene.active.fire_direction = Vector2.RIGHT
    scene.active._update_breath_lights()
    await create_timer(0.2).timeout
    print("LIGHT_BASELINE breath_lights=", get_nodes_in_group("terrain_area_lights").size())
    await sample("fire_breath_overlap")
    scene.queue_free()
    quit()
