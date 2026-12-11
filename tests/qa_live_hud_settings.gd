extends SceneTree

func _initialize() -> void:
    run.call_deferred()

func run() -> void:
    for path in [
        "res://scenes/stages/ancient_forest/Stage1QA.tscn",
        "res://scenes/qa/characters/ClassSkillQA.tscn",
        "res://scenes/qa/characters/ClassTerrainQA.tscn",
        "res://scenes/qa/combat/GameTerrainQA.tscn",
    ]:
        var scene_name: String = path.get_file().get_basename()
        var scene = load(path).instantiate()
        if scene_name != "Stage1QA":
            scene.initial_class = 0
        root.add_child(scene)
        var actor: Node2D
        var stage: bool = scene_name == "Stage1QA"
        if stage:
            assert(scene.activate_character(0))
            actor = scene.player
        else:
            actor = scene.active
        var hud = actor.get_node("SkillHUD")
        var encounter = actor.get_node("EncounterQA")
        var overlay = actor.get_node("InGameOverlay" if stage else "InGameOverlayQA")
        assert(is_equal_approx(hud.hud.modulate.a, overlay.hud_opacity))
        assert(is_equal_approx(hud.control_size, overlay.control_size))

        overlay.hud_opacity_changed.emit(0.37)
        overlay.control_size_changed.emit(0.88)
        assert(is_equal_approx(hud.hud.modulate.a, 0.37), "%s must apply live opacity to skill controls" % scene_name)
        assert(is_equal_approx(encounter.hud_tint.modulate.a, 0.37), "%s must apply live opacity to the encounter panel" % scene_name)
        assert(is_equal_approx(hud.control_size, 0.88), "%s must apply live control size" % scene_name)
        for size in [Vector2i(1280, 720), Vector2i(960, 432), Vector2i(800, 600)]:
            root.size = size
            await process_frame
            await process_frame
            var row: Control = hud.party_status.party_rows[0].row
            var row_transform := row.get_global_transform_with_canvas()
            var expected := row_transform * Vector2(row.size.x + 10.0, 0)
            var launcher: Button = overlay.launcher.get_node("MenuButton")
            var actual := launcher.get_global_transform_with_canvas().origin
            assert(actual.distance_to(expected) < 1.5, "%s menu launcher did not track the party row at %s" % [scene_name, root.size])
        scene.queue_free()
        await process_frame
    print("QA_LIVE_HUD_SETTINGS_OK")
    quit()
