extends SceneTree

func _initialize() -> void:
    call_deferred("run")

func run() -> void:
    for index in range(8):
        var stage = load("res://scenes/stages/ancient_forest/Stage1QA.tscn").instantiate()
        root.add_child(stage)
        await process_frame
        assert(stage.activate_character(index))
        var actor = stage.player
        actor.body.global_position = Vector2(4000, 1536)
        assert(is_equal_approx(actor._camera_base_y(), 1486.0))
        if index == 0:
            check_multitouch_pan(actor)
        assert(actor.has_method("set_camera_pan"))
        actor.set_camera_pan(Vector2(1000, 0), true)
        assert(is_equal_approx(actor.get_meta("stage_camera_pan_target").length(), 384.0))
        actor.get_node("Camera2D").global_position = Vector2(4000, 1278)
        actor._process(1.0)
        if actor.has_method("_update_camera_and_pointer"):
            actor._update_camera_and_pointer(1.0)
        else:
            actor._update_camera()
        assert(actor.get_node("Camera2D").global_position.x > 4100.0)
        actor.set_camera_pan(Vector2.ZERO, false)
        if actor.has_method("_camera_min_x"):
            assert(actor._camera_min_x() == 640.0)
            assert(actor._camera_max_x() == 7552.0)
        actor.body.global_position = Vector2(6208, 1536)
        actor.body.velocity = Vector2.ZERO
        for frame in range(120): await physics_frame
        assert(absf(actor.get_node("Camera2D").global_position.y - (actor.body.global_position.y - 50.0)) < 10.0)
        stage.free()
    print("STAGE1_CAMERA_TEST_OK")
    quit()

func check_multitouch_pan(actor: Node) -> void:
    var hud: Node = actor.get_node("SkillHUD")
    var view := Rect2(0, 0, 1584, 720)
    var inset := Rect2(36, 12, 1512, 680)
    hud._apply_layout(view, inset)
    var movement: Vector2 = hud.bases.move.get_rect().get_center()
    var pan_start := Vector2(300, 240)
    var attack: Vector2 = hud.bases.attack.get_rect().get_center() + hud.right_controls.position
    touch(hud, 1, movement, true)
    drag(hud, 1, movement + Vector2(60, 0))
    touch(hud, 2, pan_start, true)
    assert(hud.owners.get(2) == "camera_pan", "The area above the movement stick should accept a second finger")
    drag(hud, 2, pan_start + Vector2(36, -24))
    assert(actor.get_meta("stage_camera_pan_target").is_equal_approx(Vector2(72, -48)))
    assert(Input.is_action_pressed("qa_right"))
    touch(hud, 3, attack, true)
    assert(hud.owners.get(3) == "attack" and Input.is_action_pressed("qa_attack"))
    drag(hud, 2, attack)
    assert(hud.owners.get(2) == "camera_pan" and hud.owners.get(3) == "attack")
    assert(is_equal_approx(actor.get_meta("stage_camera_pan_target").length(), 384.0))
    touch(hud, 2, attack, false, true)
    assert(actor.get_meta("stage_camera_pan_target") == Vector2.ZERO)
    assert(Input.is_action_pressed("qa_right") and Input.is_action_pressed("qa_attack"), "A canceled pan must release only its own finger")
    touch(hud, 4, attack, true)
    assert(not hud.owners.has(4), "An occupied attack stick should never start a pan")
    touch(hud, 3, attack, false)

    touch(hud, 2, pan_start, true)
    touch(hud, 4, pan_start, true)
    assert(not hud.owners.has(4), "Only one finger should own camera panning")
    drag(hud, 2, pan_start + Vector2(40, 0))
    var skill: Vector2 = hud.slots[1].frame.get_rect().get_center() + hud.right_controls.position
    touch(hud, 3, skill, true)
    assert(Input.is_action_pressed("qa_skill_1") and Input.is_action_pressed("qa_right"))
    touch(hud, 3, skill, false)
    assert(not Input.is_action_pressed("qa_skill_1"))
    touch(hud, 1, movement, false)
    assert(not Input.is_action_pressed("qa_right") and actor.get_meta("stage_camera_pan_target").is_equal_approx(Vector2(80, 0)))
    touch(hud, 2, pan_start, false)
    assert(actor.get_meta("stage_camera_pan_target") == Vector2.ZERO)

    var right_pan_start := Vector2(700, 220)
    touch(hud, 5, right_pan_start, true)
    assert(hud.owners.get(5) == "camera_pan", "The right-side pan area should still work")
    drag(hud, 5, right_pan_start + Vector2(40, 0))
    touch(hud, 1, movement, true)
    drag(hud, 1, movement + Vector2(60, 0))
    actor._begin_skill(0)
    actor.get_node("InGameOverlay").open_menu()
    assert(hud.owners.is_empty() and actor.get_meta("stage_camera_pan_target") == Vector2.ZERO, "Opening the menu should release the pan")
    assert(not Input.is_action_pressed("qa_right") and actor.transition == "skill_whirlwind", "Pausing during a pan must release movement and preserve an active skill")
    actor.get_node("InGameOverlay").close_overlay()
    actor.cancel_skill()

    hud.party_status.set_party(1, {"name": "Rogue", "state": "alive", "health": 120, "max_health": 120})
    var row: Control = hud.party_status.party_rows[1].row
    var party_point: Vector2 = hud.canvas.get_global_transform().affine_inverse() * row.get_global_rect().end - Vector2(12, 12)
    touch(hud, 6, party_point, true)
    assert(not hud.owners.has(6), "A visible party row should keep its touch surface")

func touch(hud: Node, id: int, point: Vector2, pressed: bool, canceled := false) -> void:
    var event := InputEventScreenTouch.new()
    event.index = id
    event.position = hud.canvas.get_global_transform() * point
    event.pressed = pressed
    event.canceled = canceled
    hud._input(event)

func drag(hud: Node, id: int, point: Vector2) -> void:
    var event := InputEventScreenDrag.new()
    event.index = id
    event.position = hud.canvas.get_global_transform() * point
    hud._input(event)
