extends SceneTree

func _initialize() -> void:
    run.call_deferred()

func run() -> void:
    var world := Node2D.new()
    root.add_child(world)
    var camera := Camera2D.new()
    world.add_child(camera)
    camera.make_current()
    var wolf := Node2D.new()
    world.add_child(wolf)
    var audio = load("res://scripts/warrior_qa_audio.gd").new()
    audio.manifest_path = "res://docs/forest-monsters-qa-sounds.json"
    wolf.add_child(audio)
    await process_frame
    var center := camera.get_screen_center_position()
    wolf.global_position = center
    var player: AudioStreamPlayer = audio.play_cue("0_attack", wolf)
    assert(is_instance_valid(player))
    assert(is_equal_approx(player.volume_db, -6.0))
    wolf.global_position = center + Vector2(900, 0)
    audio._process(0.0)
    assert(is_equal_approx(player.volume_db, -6.0 + linear_to_db(0.5)))
    camera.zoom = Vector2(2, 2)
    audio._process(0.0)
    assert(is_equal_approx(player.volume_db, -6.0 + linear_to_db(0.5)))
    wolf.global_position = center + Vector2(1800, 0)
    audio._process(0.0)
    assert(is_equal_approx(player.volume_db, -80.0))
    camera.global_position += Vector2(1800, 0)
    camera.force_update_scroll()
    audio._process(0.0)
    assert(is_equal_approx(player.volume_db, -6.0))
    var fixed: AudioStreamPlayer = audio.play_cue("0_impact", center)
    assert(is_equal_approx(fixed.volume_db, -80.0))
    var default_source: AudioStreamPlayer = audio.play_cue("0_attack")
    assert(is_equal_approx(default_source.volume_db, -6.0))
    default_source.set_meta("fade_gain", 0.5)
    audio._update_spatial_volume(default_source)
    assert(is_equal_approx(default_source.volume_db, -6.0 + linear_to_db(0.5)))
    for class_id: String in ["warrior", "rogue", "archer", "paladin", "priest", "fire-mage", "frost-mage", "arcane-mage"]:
        var player_audio = load("res://scripts/warrior_qa_audio.gd").new()
        player_audio.manifest_path = "res://docs/%s-phase3-sound-manifest.json" % class_id
        wolf.add_child(player_audio)
        var steps: AudioStreamPlayer = player_audio.play_cue("footstep", wolf)
        assert(is_instance_valid(steps))
        assert(is_equal_approx(steps.volume_db, -6.0 + linear_to_db(0.70)), class_id)
        wolf.global_position.x += 900.0
        player_audio._process(0.0)
        assert(is_equal_approx(steps.volume_db, -6.0 + linear_to_db(0.35)), class_id)
        wolf.global_position.x -= 900.0
        player_audio.spatial_enabled = false
        steps = player_audio.play_cue("footstep")
        assert(is_instance_valid(steps) and is_equal_approx(steps.volume_db, -6.0 + linear_to_db(0.70)), class_id)
        player_audio.free()
    world.queue_free()
    await process_frame
    print("TERRAIN_CAMERA_DISTANCE_AUDIO_OK")
    quit()
