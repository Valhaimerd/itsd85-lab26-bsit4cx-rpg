extends SceneTree

var failures := 0

func check(ok: bool, message: String) -> void:
    if not ok:
        failures += 1
        push_error(message)

func _initialize() -> void:
    run.call_deferred()

func run() -> void:
    var qa = load("res://tests/fixtures/class_qa/ArcaneMageSkillQA.tscn").instantiate()
    root.add_child(qa)
    current_scene = qa
    await create_timer(0.3).timeout
    qa._begin_arcane(2)
    qa.transition = "rogue_arcane_channel"
    qa.current.play("cast_hold")
    qa.current.frame = 0
    qa.facing = 1
    check(qa._staff_tip_offset().is_equal_approx(Vector2(36, -56)), "Casting origin must match the measured staff gem")
    for frame in range(8):
        qa.arcane_channel_time = (float(frame) + 0.1) / 10.0
        qa._update_beam_visual()
        check(qa.beam_start.global_position.is_equal_approx(qa.body.global_position + qa._staff_tip_offset() + Vector2(26, 0)), "Beam glow must place its native center on the staff gem")
        var texture: Texture2D = qa.beam_line.texture
        check(texture is ImageTexture and texture.get_width() == 36 and texture.get_height() == 7, "Beam tiles must repeat an independent 36 by 7 source crop")
        if texture is ImageTexture:
            var source: Image = (load(qa.skill_assets.beam_beam_body.path) as Texture2D).get_image()
            var expected := source.get_region(Rect2i(frame * 64 + 14, 29, 36, 7))
            check(texture.get_image().get_data() == expected.get_data(), "Beam tile must preserve approved pixels in each animation frame")
    qa.facing = -1
    qa.current.flip_h = true
    qa.skill_aim[2] = Vector2.LEFT * 30.0
    qa._update_beam_visual()
    check(qa._staff_tip_offset().is_equal_approx(Vector2(-36, -56)), "The measured staff anchor must mirror with the character")
    check(qa.beam_start.global_position.is_equal_approx(qa.body.global_position + qa._staff_tip_offset() + Vector2.LEFT * 26.0), "The left-facing glow must stay attached to the staff")
    qa.skill_aim[2] = Vector2.UP * 30.0
    qa._update_beam_visual()
    check(qa.beam_start.global_position.is_equal_approx(qa.body.global_position + qa._staff_tip_offset() + Vector2.UP * 26.0), "The rotated glow must stay attached to the staff")
    qa.queue_free()
    await process_frame
    print("ARCANE_BEAM_TEXTURE failures: ", failures)
    quit(1 if failures else 0)
