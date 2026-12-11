extends SceneTree

const SCENE_PATH := "res://tests/fixtures/character_action_fixture.tscn"
const MANIFEST_PATH := "res://docs/character-phase1-manifest.json"
const NAMES := ["Warrior", "Rogue", "Archer", "Paladin", "Priest", "FireMage", "FrostMage", "ArcaneMage"]
const REQUIRED := ["idle", "move", "jump", "fall", "sneak", "stand_up", "dash", "down", "downed_loop", "revived", "ghost_float"]

func _initialize() -> void:
    run_test.call_deferred()

func fail(message: String) -> void:
    push_error(message)
    quit(1)

func run_test() -> void:
    if not ResourceLoader.exists(SCENE_PATH) or not FileAccess.file_exists(MANIFEST_PATH):
        fail("Phase 1 QA scene or manifest is missing")
        return
    var data = JSON.parse_string(FileAccess.get_file_as_string(MANIFEST_PATH))
    if not data is Dictionary or not data.has("classes"):
        fail("Invalid phase 1 manifest")
        return
    var packed := load(SCENE_PATH) as PackedScene
    var qa := packed.instantiate()
    root.add_child(qa)
    current_scene = qa
    await process_frame
    for i in range(NAMES.size()):
        if not qa.select_character(i):
            fail("Could not select " + NAMES[i])
            return
        var sprite: AnimatedSprite2D = qa.get_selected_sprite()
        var actions: Dictionary = data.classes[NAMES[i]].actions
        for required in REQUIRED:
            if not actions.has(required):
                fail("Missing " + required + " for " + NAMES[i])
                return
        for forbidden in ["swipe", "whirlwind", "cast_enter", "cast_hold", "cast_release"]:
            if actions.has(forbidden):
                fail("Phase 2 action included: " + NAMES[i] + " " + forbidden)
                return
        for action in actions:
            var spec: Dictionary = actions[action]
            if not qa.preview_action(action):
                fail("Unable to preview " + NAMES[i] + " " + action)
                return
            var frames := sprite.sprite_frames
            if sprite.animation != action or frames.get_frame_count(action) != spec.frames.size() or not is_equal_approx(frames.get_animation_speed(action), float(spec.fps)) or frames.get_animation_loop(action) != spec.loop:
                fail("Playback mismatch for " + NAMES[i] + " " + action)
                return
            for j in range(spec.frames.size()):
                var texture := frames.get_frame_texture(action, j) as AtlasTexture
                if texture == null or texture.atlas.resource_path != spec.path or texture.region != Rect2(int(spec.frames[j]) * 64, 0, 64, 64):
                    fail("Frame mapping mismatch for " + NAMES[i] + " " + action)
                    return
        qa.stop_preview()
    if not data.classes.Priest.actions.has("attack_move_forward") or not String(data.classes.Priest.actions.attack_move_forward.status).contains("review"):
        fail("Priest forward attack must remain marked review-required in QA")
        return
    qa.select_character(0)
    await physics_frame
    await physics_frame
    var before: float = qa.get_controlled_body().position.x
    Input.action_press("qa_right")
    await create_timer(0.25).timeout
    Input.action_release("qa_right")
    if qa.get_controlled_body().position.x <= before:
        fail("Selected character did not move right")
        return
    for i in range(1, NAMES.size()):
        var other := qa.get_node(NAMES[i]) as AnimatedSprite2D
        if other == null or other.animation != &"idle" or not other.is_playing():
            fail("Unselected character did not remain idle: " + NAMES[i])
            return
    Input.action_press("qa_jump")
    await physics_frame
    Input.action_release("qa_jump")
    await create_timer(0.15).timeout
    if qa.get_controlled_body().is_on_floor():
        fail("Selected character did not jump")
        return
    await create_timer(1.2).timeout
    if not qa.request_down():
        fail("Grounded down action was rejected")
        return
    await create_timer(1.0).timeout
    if qa.get_selected_sprite().animation != &"downed_loop":
        fail("Down did not transition to downed loop")
        return
    if not qa.request_revive():
        fail("Revival was rejected from downed loop")
        return
    await create_timer(1.0).timeout
    if qa.get_selected_sprite().animation != &"idle":
        fail("Revival did not return to idle")
        return
    Input.action_press("qa_crouch")
    await create_timer(1.0).timeout
    if not qa.crouched:
        fail("Could not enter crouch for clearance check")
        return
    var blocker := StaticBody2D.new()
    var blocker_shape := CollisionShape2D.new()
    var rectangle := RectangleShape2D.new()
    rectangle.size = Vector2(80, 10)
    blocker_shape.shape = rectangle
    blocker.add_child(blocker_shape)
    qa.add_child(blocker)
    blocker.position = qa.get_controlled_body().position + Vector2(0, -75)
    await physics_frame
    Input.action_release("qa_crouch")
    await create_timer(0.15).timeout
    if not qa.crouched or not qa.notice.contains("clearance blocked"):
        fail("Crouch ignored overhead clearance")
        return
    if not qa.request_down():
        fail("Crouched grounded down was rejected")
        return
    await create_timer(0.9).timeout
    if not qa.request_revive():
        fail("Crouched downed revival was rejected")
        return
    await create_timer(0.9).timeout
    if not qa.crouched:
        fail("Revival restored standing collision despite the obstruction")
        return
    blocker.queue_free()
    await create_timer(1.1).timeout
    if qa.crouched or qa.get_selected_sprite().animation != &"idle":
        fail("Crouched revival did not restore standing after clearance")
        return
    print("PHASE1_CHECK 8 classes, ", qa.get_total_action_count(), " action mappings, phase 2 excluded, movement/jump/down/revive and crouch clearance passed")
    quit()
