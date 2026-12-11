extends SceneTree

func _initialize() -> void:
    run_test.call_deferred()

func fail(message: String) -> void:
    push_error(message)
    quit(1)

func run_test() -> void:
    if not ResourceLoader.exists("res://tests/fixtures/class_qa/WarriorSkillQA.tscn"):
        fail("Warrior phase 2 skill test scene is missing")
        return
    var scene = (load("res://tests/fixtures/class_qa/WarriorSkillQA.tscn") as PackedScene).instantiate()
    root.add_child(scene)
    current_scene = scene
    await process_frame
    if scene.get_node_or_null("SkillHUD") == null or scene.get_node_or_null("TestEnemy") == null or not scene.get_node("SkillHUD").has_method("begin_pointer"):
        fail("Warrior phase 2 test needs its control HUD and target fixture")
        return
    if scene.get_node("Floor/CollisionShape2D").shape.size.x < 2400.0:
        fail("Warrior phase 2 floor is not expanded")
        return
    for action in ["whirlwind", "throw_ground", "throw_air", "wild_activate", "wild_run", "berserk_start", "berserk_loop"]:
        if not scene.get_selected_sprite().sprite_frames.has_animation(action):
            fail("Missing Warrior skill body animation: " + action)
            return
    var frames: SpriteFrames = scene.get_selected_sprite().sprite_frames
    if frames.get_frame_count("whirlwind") != 12 or not is_equal_approx(frames.get_animation_speed("whirlwind"), 15.0) or not frames.get_animation_loop("whirlwind"):
        fail("Whirlwind body must loop all 12 frames at a 15 FPS base rate")
        return
    var last_frame := frames.get_frame_texture("whirlwind", 11) as AtlasTexture
    if last_frame == null or last_frame.atlas.get_size() != Vector2(768, 64) or last_frame.region != Rect2(704, 0, 64, 64):
        fail("Whirlwind must sample the final cell of the twelve-frame body strip")
        return
    var preview := AnimatedSprite2D.new()
    preview.sprite_frames = frames
    preview.animation = &"whirlwind"
    root.add_child(preview)
    var played: Array[int] = []
    preview.frame_changed.connect(func() -> void: played.append(preview.frame))
    preview.play()
    await create_timer(1.8).timeout
    preview.stop()
    if played.size() < 24:
        fail("Whirlwind did not complete two loops at its base playback rate")
        return
    for index in range(24):
        if played[index] != (index + 1) % 12:
            fail("Whirlwind must advance through each phase and wrap from frame 12 to frame 1")
            return
    print("WARRIOR_PHASE2_SCENE expanded arena, controls, fixture and skill body mappings passed")
    quit()
