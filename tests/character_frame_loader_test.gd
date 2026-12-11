extends SceneTree

const Frames = preload("res://scripts/characters/shared/character_frame_loader.gd")

func _initialize() -> void:
    var manifest = JSON.parse_string(FileAccess.get_file_as_string("res://docs/character-phase1-manifest.json"))
    for character in manifest.classes:
        var actor := AnimatedSprite2D.new()
        var actions: Dictionary = manifest.classes[character].actions
        assert(Frames.configure(actor, actions))
        for action in actions:
            var spec: Dictionary = actions[action]
            assert(actor.sprite_frames.get_frame_count(action) == spec.frames.size())
            assert(is_equal_approx(actor.sprite_frames.get_animation_speed(action), float(spec.fps)))
            assert(actor.sprite_frames.get_animation_loop(action) == spec.loop)
            for i in range(spec.frames.size()):
                var frame := actor.sprite_frames.get_frame_texture(action, i) as AtlasTexture
                assert(frame.region == Rect2(int(spec.frames[i]) * 64, 0, 64, 64))
        actor.free()
    var selected = Frames.create_selected(manifest.classes, "Rogue")
    assert(selected != null and selected.name == "Rogue")
    assert(selected.sprite_frames.has_animation("idle"))
    selected.free()
    assert(Frames.create_selected(manifest.classes, "Unknown") == null)
    print("CHARACTER_FRAME_LOADER_OK")
    quit()
