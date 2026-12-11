extends SceneTree

func _initialize() -> void:
    run_test.call_deferred()

func fail(message: String) -> void:
    push_error(message)
    quit(1)

func run_test() -> void:
    var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://docs/character-phase1-manifest.json"))
    var spec: Dictionary = data.classes.FireMage.actions.move
    var qa = (load("res://tests/fixtures/character_action_fixture.tscn") as PackedScene).instantiate()
    root.add_child(qa)
    current_scene = qa
    await process_frame
    qa.select_character(5)
    await physics_frame
    await physics_frame
    var sprite: AnimatedSprite2D = qa.get_selected_sprite()
    var image: Image = (load(spec.path) as Texture2D).get_image()
    qa.preview_action("move")
    sprite.pause()
    for facing_left in [false, true]:
        sprite.flip_h = facing_left
        for frame in range(spec.frames.size()):
            sprite.frame = frame
            var bottom := -1
            for y in range(63, -1, -1):
                for x in range(64):
                    if image.get_pixel(int(spec.frames[frame]) * 64 + x, y).a >= 128.0 / 255.0:
                        bottom = y
                        break
                if bottom >= 0:
                    break
            var visible_y := sprite.to_global(Vector2(0, bottom - 32 + sprite.offset.y)).y
            if bottom < 0 or absf(visible_y - qa.get_controlled_body().global_position.y) > 0.3:
                fail("Fire walk frame %d facing_left=%s has incorrect placement" % [frame, facing_left])
                return
    qa.stop_preview()
    if sprite.animation != &"idle" or sprite.offset != Vector2.ZERO:
        fail("Walk preview leaked its offset into idle")
        return
    Input.action_press("qa_right")
    await physics_frame
    await physics_frame
    if sprite.animation != &"move" or sprite.offset != Vector2(0, 4):
        fail("Walking did not select the grounded move clip")
        return
    Input.action_release("qa_right")
    await physics_frame
    await physics_frame
    if sprite.animation != &"idle" or sprite.offset != Vector2.ZERO:
        fail("Stopping did not restore idle's anchor")
        return
    qa.preview_action("move")
    qa.select_character(0)
    if sprite.animation != &"idle" or sprite.offset != Vector2.ZERO:
        fail("Class switch leaked the walk offset")
        return
    print("FIRE_WALK_GROUNDING 8 frames, both facings, gameplay, preview and reset passed")
    quit()
