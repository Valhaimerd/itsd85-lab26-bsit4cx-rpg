extends SceneTree

func _initialize() -> void:
    run.call_deferred()

func run() -> void:
    var qa = load("res://scenes/qa/combat/GameTerrainQA.tscn").instantiate()
    qa.initial_class = 0
    root.add_child(qa)
    await process_frame
    for index in [0, 2, 5, 6, 7]:
        qa.switch_class(index)
        await physics_frame
        var platform = qa.active.get_node("SoftPlatform")
        var exclusions = preload("res://scripts/area_projectile_terrain.gd").one_way_exclusions(qa.active)
        assert(platform.get_rid() in exclusions)
        print("GAMETERRAIN_PLATFORM_EXCLUSION_OK ", index)
    qa.free()
    quit()
