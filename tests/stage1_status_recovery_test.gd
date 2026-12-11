extends SceneTree

func _initialize() -> void:
    call_deferred("run")

func run() -> void:
    for index in range(8):
        var stage = load("res://scenes/stages/ancient_forest/Stage1QA.tscn").instantiate()
        root.add_child(stage)
        await process_frame
        assert(stage.activate_character(index))
        var actor = stage.player
        var driver = actor.get_node_or_null("GameTerrainStatusDriver")
        if driver:
            driver.suspended = true
            actor.set_physics_process(false)
            driver.finish(0.016)
            assert(actor.is_physics_processing())
        stage.free()
    print("STAGE1_STATUS_RECOVERY_OK")
    quit()
