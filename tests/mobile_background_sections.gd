extends SceneTree

func _initialize() -> void:
    run.call_deferred()

func run() -> void:
    var builder = load("res://scripts/terrain_environment_builder.gd")
    for spec in [[1024, 512, 128, Vector2(2, 2)], [2172, 724, 256, Vector2.ONE]]:
        var image := Image.create(spec[0], spec[1], false, Image.FORMAT_RGBA8)
        var texture := ImageTexture.create_from_image(image)
        var parent := Node2D.new()
        root.add_child(parent)
        var origin := Vector2(-53, 27)
        builder.add_background_sections(parent, texture, spec[2], spec[3], origin)
        var covered := 0.0
        for piece in parent.get_children():
            assert(piece.texture == texture and piece.region_rect.position.x == covered)
            assert(piece.position.is_equal_approx(origin + Vector2(covered * spec[3].x, 0)))
            assert(piece.region_rect.size.y == spec[1] and piece.scale == spec[3])
            covered += piece.region_rect.size.x
        assert(covered == spec[0])
        parent.queue_free()
    print("MOBILE_BACKGROUND_SECTIONS_OK")
    await process_frame
    quit()
