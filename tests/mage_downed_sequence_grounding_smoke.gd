extends SceneTree

const CASES := [[5, "FireMage"], [6, "FrostMage"], [7, "ArcaneMage"]]

func _initialize() -> void:
    run_test.call_deferred()

func fail(message: String) -> void:
    push_error(message)
    quit(1)

func bottom_row(image: Image, source_frame: int) -> int:
    for y in range(63, -1, -1):
        for x in range(64):
            if image.get_pixel(source_frame * 64 + x, y).a >= 128.0 / 255.0:
                return y
    return -1

func run_test() -> void:
    var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://docs/character-phase1-manifest.json"))
    var qa = (load("res://tests/fixtures/character_action_fixture.tscn") as PackedScene).instantiate()
    root.add_child(qa)
    current_scene = qa
    await process_frame
    for item in CASES:
        var index: int = item[0]
        var name: String = item[1]
        qa.select_character(index)
        await physics_frame
        await physics_frame
        var sprite: AnimatedSprite2D = qa.get_selected_sprite()
        for action in ["down", "downed_loop", "revived"]:
            var spec: Dictionary = data.classes[name].actions[action]
            var image: Image = (load(spec.path) as Texture2D).get_image()
            qa.preview_action(action)
            sprite.pause()
            for facing_left in [false, true]:
                sprite.flip_h = facing_left
                for frame in range(spec.frames.size()):
                    sprite.frame = frame
                    var bottom := bottom_row(image, int(spec.frames[frame]))
                    var visible_y := sprite.to_global(Vector2(0, bottom - 32 + sprite.offset.y)).y
                    if bottom < 0 or absf(visible_y - qa.get_controlled_body().global_position.y) > 0.3:
                        fail(name + " " + action + " frame " + str(frame) + " is not aligned")
                        return
        qa.stop_preview()
        if sprite.offset != Vector2.ZERO:
            fail(name + ": preview offset leaked into idle")
            return
        for surface in ["ground", "platform"]:
            qa.select_character(index)
            var body: CharacterBody2D = qa.get_controlled_body()
            body.global_position = Vector2(795, 560) if surface == "ground" else Vector2(795, 431)
            for tick in range(12):
                await physics_frame
            if not body.is_on_floor() or not qa.request_down():
                fail(name + ": could not enter down on " + surface)
                return
            await create_timer(0.9).timeout
            if sprite.animation != &"downed_loop" or not qa.request_revive():
                fail(name + ": could not revive on " + surface)
                return
            await create_timer(0.9).timeout
            if sprite.animation != &"idle" or sprite.offset != Vector2.ZERO:
                fail(name + ": revival failed to reset on " + surface)
                return
        qa.select_character(index)
        await physics_frame
        await physics_frame
        if not qa.request_down():
            fail(name + ": could not enter down for ghost check")
            return
        await create_timer(0.9).timeout
        Input.action_press("qa_ghost")
        await physics_frame
        await physics_frame
        Input.action_release("qa_ghost")
        if sprite.animation != &"ghost_float" or sprite.offset != Vector2.ZERO:
            fail(name + ": ghost retained a grounding offset")
            return
        qa.select_character(0)
        if sprite.animation != &"idle" or sprite.offset != Vector2.ZERO:
            fail(name + ": class switch retained a grounding offset")
            return
        print("MAGE_DOWNED_GROUNDING ", name, " 24 frames, both facings, two surfaces, ghost and class-switch cleanup passed")
    quit()
