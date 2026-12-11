extends SceneTree

func _initialize() -> void:
    run.call_deferred()

func run() -> void:
    var qa = load("res://tests/fixtures/character_action_fixture.tscn").instantiate()
    root.add_child(qa)
    current_scene = qa
    await create_timer(0.25).timeout
    assert(qa.select_character(4))
    await create_timer(0.2).timeout
    var sprite: AnimatedSprite2D = qa.get_selected_sprite()
    var frames := sprite.sprite_frames
    assert(frames.get_frame_count("jump") == 8)
    assert(is_equal_approx(frames.get_animation_speed("jump"), 20.0))
    var seen := {}
    Input.action_press("qa_jump")
    await physics_frame
    Input.action_release("qa_jump")
    for i in range(70):
        await physics_frame
        if sprite.animation == &"jump":
            seen[sprite.frame] = true
        elif sprite.animation == &"fall":
            break
    assert(seen.size() == 8, "Every jump frame must play before the fall")
    assert(sprite.animation == &"fall", "Jump must transition to fall at the apex")
    print("Priest jump V4: all eight frames played before the fall")
    qa.queue_free()
    await process_frame
    quit()
