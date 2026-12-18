extends SceneTree

func _initialize() -> void:
    run.call_deferred()

func run() -> void:
    var packed := load("res://tests/fixtures/class_qa/ArcherSkillQA.tscn") as PackedScene
    if packed == null:
        push_error("Archer Phase 2 QA scene must exist")
        quit(1)
        return
    var scene := packed.instantiate()
    root.add_child(scene)
    current_scene = scene
    await create_timer(0.3).timeout
    assert(scene.selected == 2, "Archer must be the controlled character")
    assert(scene.has_method("fire_archer_arrow"), "Archer must support independent arrows")
    var archer: AnimatedSprite2D = scene.current
    for action in [&"aim_hold_forward", &"aim_hold_up", &"aim_hold_down", &"bow_release", &"rain_hold", &"rain_fire"]:
        archer.animation = action
        var offsets: Vector2 = archer.get_instance_shader_parameter(&"highlight_offsets")
        assert(offsets.x > 0.0 and offsets.y > 0.0, "%s must use idle-matched highlights" % action)
    for action in [&"idle", &"ghost_float", &"move", &"bow_draw", &"rain_draw"]:
        archer.animation = action
        assert(archer.get_instance_shader_parameter(&"highlight_offsets") == Vector2.ZERO, "%s uses the native palette directly" % action)
    for action in [&"move", &"bow_draw", &"rain_draw"]:
        var sheet := archer.sprite_frames.get_frame_texture(action, 0) as AtlasTexture
        var expected := "_V6.png" if action == &"move" else "_LIGHTING_V2.png"
        assert(sheet.atlas.resource_path.ends_with(expected), "%s must use the reviewed sheet" % action)
    print("ARCHER_PHASE2_SMOKE passed")
    quit(0)
