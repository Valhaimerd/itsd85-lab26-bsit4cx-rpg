extends SceneTree

const CATALOG = preload("res://scripts/character_catalog.gd")

func _initialize() -> void:
    call_deferred("run")

func run() -> void:
    for index in CATALOG.IDS.size():
        var script = load(CATALOG.actor_path(index))
        var player = script.new()
        player.stage_character_index = index
        var camera := Camera2D.new()
        camera.name = "Camera2D"
        player.add_child(camera)
        root.add_child(player)
        await process_frame
        assert(player.current != null and player.selected == index)
        assert(player.current.visible)
        assert(player.current.sprite_frames.has_animation("idle"))
        assert(not player.has_node("TestEnemy"))
        assert(not player.has_node("TestEnemy2"))
        assert(not player.has_node("EncounterQA"))
        assert(not player.has_node("InGameOverlayQA"))
        player.free()
    print("STAGE1_CLASS_INITIALIZATION_OK")
    quit()
