extends SceneTree
func _initialize() -> void:
    run.call_deferred()
func run() -> void:
    var qa = load("res://scenes/qa/combat/GameTerrainQA.tscn").instantiate()
    qa.initial_class = 0
    root.add_child(qa)
    await process_frame
    qa.switch_class(2)
    await physics_frame
    var actor = qa.active
    var platform = actor.get_node("SoftPlatform")
    var shape = platform.get_node("CollisionShape2D")
    var center: Vector2 = shape.global_position + Vector2(0, -shape.shape.size.y * 0.5)
    for offset in [-40.0, 40.0]:
        var landing: Dictionary = actor._rain_landing(center, platform, offset)
        assert(landing.collider == platform and absf(landing.position.x - center.x - offset) < 2.0)
    print("GAME_TERRAIN_RAIN_SURFACE_OK")
    qa.free()
    quit()
