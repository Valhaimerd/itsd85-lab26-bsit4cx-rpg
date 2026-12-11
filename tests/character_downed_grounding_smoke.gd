extends SceneTree

const SCENE_PATH := "res://tests/fixtures/character_action_fixture.tscn"
const MANIFEST_PATH := "res://docs/character-phase1-manifest.json"
const NAMES := ["Warrior", "Rogue", "Archer", "Paladin", "Priest", "FireMage", "FrostMage", "ArcaneMage"]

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
    var data = JSON.parse_string(FileAccess.get_file_as_string(MANIFEST_PATH))
    var qa := (load(SCENE_PATH) as PackedScene).instantiate()
    root.add_child(qa)
    current_scene = qa
    await process_frame
    var floor_y: float = qa.get_node("Floor").global_position.y - 80.0
    for i in range(NAMES.size()):
        var name: String = NAMES[i]
        if not qa.select_character(i):
            fail("Could not select " + name)
            return
        await physics_frame
        await physics_frame
        if not qa.request_down():
            fail(name + ": grounded down was rejected")
            return
        await create_timer(0.9).timeout
        var sprite: AnimatedSprite2D = qa.get_selected_sprite()
        if sprite.animation != &"downed_loop":
            fail(name + ": down did not enter the loop")
            return
        var spec: Dictionary = data.classes[name].actions.downed_loop
        var texture := load(spec.path) as Texture2D
        var image := texture.get_image()
        var seen: Dictionary = {}
        var finish_at := Time.get_ticks_msec() + 1700
        while Time.get_ticks_msec() < finish_at:
            await process_frame
            var frame := sprite.frame
            var row := bottom_row(image, int(spec.frames[frame]))
            if row < 0:
                fail(name + ": downed loop frame is empty")
                return
            # AnimatedSprite2D is centered on a 64x64 cell; offset is in
            # unscaled sprite pixels and must place row 58 on the floor line.
            var visible_y := sprite.to_global(Vector2(0, row - 32 + sprite.offset.y)).y
            if absf(visible_y - floor_y) > 0.3:
                fail(name + " frame " + str(frame) + " floats or sinks: bottom=" + str(visible_y) + ", floor=" + str(floor_y))
                return
            seen[frame] = true
        if seen.size() != spec.frames.size():
            fail(name + ": not all loop frames were observed: " + str(seen.keys()))
            return
        sprite.flip_h = true
        await process_frame
        var flipped_row := bottom_row(image, int(spec.frames[sprite.frame]))
        if absf(sprite.to_global(Vector2(0, flipped_row - 32 + sprite.offset.y)).y - floor_y) > 0.3:
            fail(name + ": horizontally flipped loop is not grounded")
            return
        sprite.flip_h = false
        if i == 0:
            qa.select_character(1)
            if sprite.animation != &"idle" or sprite.offset != Vector2.ZERO:
                fail("Changing class did not clear the previous loop offset")
                return
            qa.select_character(0)
            await physics_frame
            await physics_frame
            if not qa.request_down():
                fail("Could not re-enter down after class switch")
                return
            await create_timer(0.9).timeout
        if i == 1:
            Input.action_press("qa_ghost")
            await physics_frame
            await physics_frame
            Input.action_release("qa_ghost")
            if sprite.animation != &"ghost_float" or sprite.offset != Vector2.ZERO:
                fail("Ghost state retained the grounded-loop offset")
                return
            qa.select_character(i)
            await physics_frame
            await physics_frame
            if not qa.request_down():
                fail("Could not re-enter down after ghost test")
                return
            await create_timer(0.9).timeout
        if not qa.request_revive():
            fail(name + ": revival failed")
            return
        var revive_spec: Dictionary = data.classes[name].actions.revived
        var revive_offsets: Array = revive_spec.get("qa_grounding", {}).get("offset_y_native", [])
        var expected_revive_y := float(revive_offsets[0]) if not revive_offsets.is_empty() else 0.0
        if sprite.offset != Vector2(0, expected_revive_y):
            fail(name + ": revival did not apply its own placement")
            return
        await create_timer(0.9).timeout
        if sprite.animation != &"idle" or sprite.offset != Vector2.ZERO:
            fail(name + ": idle did not restore its original anchor")
            return
        if not qa.preview_action("downed_loop"):
            fail(name + ": clip preview unavailable")
            return
        var preview_row := bottom_row(image, int(spec.frames[sprite.frame]))
        if absf(sprite.to_global(Vector2(0, preview_row - 32 + sprite.offset.y)).y - floor_y) > 0.3:
            fail(name + ": clip preview is not grounded")
            return
        qa.stop_preview()
        if sprite.offset != Vector2.ZERO:
            fail(name + ": clip preview leaked its offset into idle")
            return
        print("DOWNED_GROUNDING ", name, " all ", seen.size(), " frames grounded; revival and preview reset passed")
    print("DOWNED_GROUNDING_CHECK all eight classes and 64 loop frames passed")
    quit()
