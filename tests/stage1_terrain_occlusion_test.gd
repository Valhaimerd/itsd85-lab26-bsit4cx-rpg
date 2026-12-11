extends SceneTree

func _initialize() -> void:
    run.call_deferred()

func run() -> void:
    var stage = load("res://scenes/stages/ancient_forest/Stage1QA.tscn").instantiate()
    root.add_child(stage)
    await physics_frame
    var space = stage.get_world_2d().direct_space_state
    var flat = space.intersect_ray(PhysicsRayQueryParameters2D.create(Vector2(64, 1200), Vector2(64, 1360), 1 << 19))
    assert(not flat.is_empty() and flat.collider.name == "0_10")
    var slope = space.intersect_ray(PhysicsRayQueryParameters2D.create(Vector2(24 * 128 + 64, 950), Vector2(24 * 128 + 64, 1150), 1 << 19))
    assert(not slope.is_empty() and slope.collider.name == "24_8")
    var platform = space.intersect_ray(PhysicsRayQueryParameters2D.create(Vector2(15 * 128 + 64, 1240), Vector2(15 * 128 + 64, 1360), 1 << 19))
    assert(platform.is_empty())
    print("STAGE1_TERRAIN_OCCLUSION_OK")
    stage.free()
    quit()
