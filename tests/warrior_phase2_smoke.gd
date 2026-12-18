extends SceneTree

func _initialize() -> void:
    run_test.call_deferred()

func fail(message: String) -> void:
    push_error(message)
    quit(1)

func check(condition: bool, message: String) -> void:
    if not condition:
        fail(message)

func visible_sole_y(sprite: AnimatedSprite2D) -> float:
    var frame := sprite.sprite_frames.get_frame_texture(sprite.animation, sprite.frame) as AtlasTexture
    var cell := Rect2i(frame.region)
    var pixels := frame.atlas.get_image()
    for y in range(cell.end.y - 1, cell.position.y - 1, -1):
        for x in range(cell.position.x, cell.end.x):
            if pixels.get_pixel(x, y).a >= 0.5:
                var edge := float(y + 1 - cell.position.y) - cell.size.y * 0.5
                return sprite.to_global(sprite.offset + Vector2(0, edge)).y
    return INF

func check_ground_attack(scene: Node, facing: int, direction: int) -> void:
    var sprite: AnimatedSprite2D = scene.current
    var idle_scale := sprite.scale
    var idle_contact: float = visible_sole_y(sprite) - scene.body.global_position.y
    var action := &"attack"
    if direction != 0:
        action = &"attack_move_forward" if direction == facing else &"attack_move_backward"
    var move := &"qa_left" if direction < 0 else &"qa_right"
    var frames: Array[int] = []
    var aim := &"qa_aim_left" if facing < 0 else &"qa_aim_right"
    if direction != 0:
        Input.action_press(move)
    Input.action_press(aim)
    Input.action_press("qa_attack")
    for tick in range(75):
        await physics_frame
        if sprite.animation != action:
            if not frames.is_empty():
                break
            continue
        if frames.has(sprite.frame):
            continue
        if frames.is_empty():
            Input.action_release("qa_attack")
        frames.append(sprite.frame)
        check(sprite.flip_h == (facing < 0), "%s keeps its selected facing" % action)
        check(sprite.scale.is_equal_approx(idle_scale * 1.04), "%s uses the same size as the other axe strikes" % action)
        var contact: float = visible_sole_y(sprite) - scene.body.global_position.y
        check(is_equal_approx(contact, idle_contact), "%s frame %d keeps its idle ground contact" % [action, sprite.frame])
    Input.action_release("qa_attack")
    Input.action_release(aim)
    if direction != 0:
        Input.action_release(move)
    for tick in range(3):
        await physics_frame
    check(frames.size() == sprite.sprite_frames.get_frame_count(action), "Normal input plays every %s frame" % action)
    check(sprite.animation == &"idle" and sprite.scale.is_equal_approx(idle_scale) and sprite.offset.is_zero_approx(),
        "%s restores the idle frame transform on recovery" % action)

func check_jump_and_fall(scene: Node) -> void:
    var sprite: AnimatedSprite2D = scene.current
    var idle_scale := sprite.scale
    var idle_contact: float = visible_sole_y(sprite) - scene.body.global_position.y
    var idle_anchor := sprite.to_local(Vector2(sprite.global_position.x, visible_sole_y(sprite)))
    var visited: Array[StringName] = []
    Input.action_press("qa_jump")
    for tick in range(90):
        await physics_frame
        if sprite.animation in [&"jump", &"fall"]:
            if not visited.has(sprite.animation):
                visited.append(sprite.animation)
                Input.action_release("qa_jump")
            check(sprite.scale.is_equal_approx(idle_scale * 1.07), "Jump and fall share the airborne body scale")
            var anchor := (sprite.transform * (idle_anchor + sprite.offset)).y
            check(is_equal_approx(anchor, idle_contact), "Airborne scaling stays anchored to the idle reference")
        elif not visited.is_empty() and scene.body.is_on_floor():
            break
    Input.action_release("qa_jump")
    check(visited == [&"jump", &"fall"], "Normal jump input reaches both ascent and descent")
    check(sprite.animation == &"idle" and sprite.scale.is_equal_approx(idle_scale) and sprite.offset.is_zero_approx(),
        "Landing restores the idle frame transform")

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
    for action in ["whirlwind", "throw_ground", "throw_air", "wild_activate", "wild_run", "berserk_stomp", "berserk_breathe", "berserk_rise"]:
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
    for facing in [-1, 1]:
        for direction in [0, facing, -facing]:
            await check_ground_attack(scene, facing, direction)
    await check_jump_and_fall(scene)
    Input.action_press("qa_skill_2")
    for tick in range(45):
        await physics_frame
        if scene.wild_left > 0.0 and scene.current.animation == &"idle":
            break
    Input.action_release("qa_skill_2")
    check(scene.wild_left > 0.0, "Wild Charge activates through its normal input")
    await check_ground_attack(scene, 1, -1)
    preview.queue_free()
    scene.queue_free()
    await process_frame
    print("WARRIOR_PHASE2_SCENE skill body mappings, grounded strikes, Wild Charge backward strike and airborne placement passed")
    quit()
