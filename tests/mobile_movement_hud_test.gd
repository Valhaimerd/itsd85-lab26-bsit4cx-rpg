extends SceneTree

class LatencySession extends Node:
    var sample := 0
    var host := true

    func latency_msec() -> int: return sample
    func is_host() -> bool: return host

class MatchView extends Node:
    var session := LatencySession.new()

    func _init() -> void: add_child(session)

func _initialize() -> void:
    run.call_deferred()

func run() -> void:
    assert(ProjectSettings.get_setting("display/window/handheld/orientation") == DisplayServer.SCREEN_SENSOR_LANDSCAPE)
    var scene: Node = load("res://tests/fixtures/class_qa/WarriorSkillQA.tscn").instantiate()
    root.add_child(scene)
    current_scene = scene
    await process_frame
    var hud = scene.get_node("SkillHUD")
    assert(is_equal_approx(hud.bases.move.size.x, 187.85))
    assert(is_equal_approx(hud.bases.attack.size.x, 214.5 * 0.85), "Attack joystick should be 15% smaller.")
    var design := Rect2(0, 0, 1280, 720)
    hud._apply_layout(design, design)
    assert(hud.bases.move.get_rect().get_center().is_equal_approx(Vector2(215.5, 505.5)))
    var attack: Rect2 = hud.bases.attack.get_rect()
    var dash: Rect2 = hud.buttons.dash.frame.get_rect()
    var revive: Rect2 = hud.buttons.revive.frame.get_rect()
    var weapon: Rect2 = hud.slots[0].frame.get_rect()
    var skill_one: Rect2 = hud.slots[1].frame.get_rect()
    var skill_two: Rect2 = hud.slots[2].frame.get_rect()
    var skill_three: Rect2 = hud.slots[3].frame.get_rect()
    var action_rectangles: Array[Rect2] = [attack, dash, revive, weapon, skill_one, skill_two, skill_three]
    assert(hud.buttons.dash.frame.size.is_equal_approx(hud.SKILL_SIZE))
    assert(hud.buttons.revive.frame.size.is_equal_approx(hud.SKILL_SIZE))
    assert(absf(attack.get_center().y + hud.right_controls.position.y - 532.175) <= 0.25)
    assert(is_equal_approx(revive.position.x - attack.end.x, hud.SLOT_GAP), "Revive should sit to the right of Attack.")
    assert(is_equal_approx(design.end.x - (hud.right_controls.position.x + revive.end.x), 47.0))
    assert(is_equal_approx(dash.end.x + hud.SLOT_GAP, weapon.position.x))
    assert(is_equal_approx(dash.position.y, weapon.position.y) and is_equal_approx(revive.position.y, weapon.position.y))
    assert(weapon.end.x < attack.position.x and is_equal_approx(weapon.end.y - attack.end.y, 11.0))
    assert(is_equal_approx(skill_one.position.x, weapon.position.x) and is_equal_approx(weapon.position.y - skill_one.end.y, hud.SLOT_GAP))
    assert(is_equal_approx(skill_two.position.y, skill_three.position.y))
    assert(is_equal_approx(skill_three.position.x - skill_two.end.x, hud.SLOT_GAP))
    assert(is_equal_approx(skill_two.merge(skill_three).get_center().x, attack.get_center().x))
    assert(is_equal_approx(attack.position.y - skill_two.end.y, hud.SLOT_GAP))
    assert(skill_two.position.x - skill_one.end.x >= hud.SLOT_GAP - 0.01)
    assert(hud.CANCEL_FOOTPRINT.end.y + hud.cancel_control.position.y <= skill_two.position.y + hud.right_controls.position.y)
    for slot: Dictionary in hud.slots:
        assert(is_equal_approx(slot.frame.size.x, 91.26 * 1.05))
    for i in range(action_rectangles.size()):
        for j in range(i + 1, action_rectangles.size()):
            assert(not action_rectangles[i].intersects(action_rectangles[j]))
    check_safe_layout(hud, design, design)
    var mockup := Rect2(0, 0, 1565, 718)
    check_safe_layout(hud, mockup, mockup)
    var mockup_buttons := [hud.bases.attack, hud.buttons.dash.frame,
        hud.slots[0].frame, hud.slots[1].frame, hud.slots[2].frame, hud.slots[3].frame]
    var mockup_centers := [Vector2(1277, 532), Vector2(1013, 587),
        Vector2(1119, 587), Vector2(1119, 481), Vector2(1224, 383), Vector2(1330, 383)]
    for index in range(mockup_buttons.size()):
        assert(mockup_buttons[index].get_global_rect().get_center().distance_to(mockup_centers[index]) <= 6.0,
            "Control %d must match the updated wide layout." % index)
    var wide := Rect2(0, 0, 1600, 720)
    check_safe_layout(hud, wide, wide)
    check_safe_layout(hud, wide, Rect2(140, 0, 1400, 665))
    var cutout_left := Rect2(80, 0, 1200, 720)
    var cutout_right := Rect2(0, 0, 1200, 720)
    check_safe_layout(hud, design, cutout_left)
    var held_on_flip: Vector2 = hud.bases.attack.get_rect().get_center() + hud.right_controls.position
    hud.begin_pointer(70, held_on_flip)
    assert(Input.is_action_pressed("qa_attack"))
    check_safe_layout(hud, design, cutout_right)
    assert(hud.owners.is_empty() and not Input.is_action_pressed("qa_attack"), "A same-size landscape flip must release held touch input")
    check_safe_layout(hud, design, Rect2(0, 0, 1180, 590))
    check_safe_layout(hud, design, Rect2(0, 0, 1080, 620))
    check_safe_layout(hud, design, Rect2(195, 200, 925, 485))
    var narrow := Rect2(0, 0, 1024, 768)
    check_safe_layout(hud, narrow, narrow)
    for tablet in [Rect2(0, 0, 1600, 1000), Rect2(0, 0, 1440, 1080), Rect2(0, 0, 2880, 2160)]:
        check_safe_layout(hud, tablet, tablet)
        assert(is_equal_approx(hud.canvas.scale.x, 1.0), "Auto caps touch control size on large views")
    hud._apply_layout(design, design)
    var original_party_scale: float = hud.party_status.get_global_transform().get_scale().x
    var held_attack: Vector2 = hud.bases.attack.get_rect().get_center() + hud.right_controls.position
    hud.begin_pointer(21, held_attack)
    assert(Input.is_action_pressed("qa_attack"))
    var held_skill: Vector2 = hud.slots[1].frame.get_rect().get_center() + hud.right_controls.position
    hud.begin_pointer(22, held_skill)
    assert(Input.is_action_pressed("qa_skill_1"))
    var tablet := Rect2(0, 0, 1440, 1080)
    hud._apply_layout(tablet, tablet)
    assert(hud.owners.is_empty() and not Input.is_action_pressed("qa_attack") and not Input.is_action_pressed("qa_skill_1"))
    hud.control_size = 1.15
    hud._apply_layout(tablet, tablet)
    assert(is_equal_approx(hud.canvas.scale.x, 1.15))
    assert(is_equal_approx(hud.party_status.get_global_transform().get_scale().x, original_party_scale))
    var tap := InputEventScreenTouch.new()
    tap.index = 23
    tap.position = hud.bases.attack.get_global_rect().get_center()
    tap.pressed = true
    hud._input(tap)
    assert(hud.owners.get(23, "") == "attack")
    tap.pressed = false
    hud._input(tap)
    assert(hud.owners.is_empty() and not Input.is_action_pressed("qa_attack"))
    var compact := Rect2(0, 0, 1024, 768)
    hud._apply_layout(compact, compact)
    var effects: Array = []
    for i in range(4):
        effects.append({"id": str(i), "icon": "", "symbol": "T", "seconds": 3.0})
    hud.party_status.set_effects(effects)
    assert(hud.party_status.status_columns == 1)
    for i in range(4):
        var frame: TextureRect = hud.party_status.status_slots[i].frame
        assert(compact.encloses(frame.get_global_rect()))
    effects.append({"id": "4", "icon": "", "symbol": "T", "seconds": 3.0})
    hud.party_status.set_effects(effects)
    assert(hud.party_status.status_columns == 2 and hud.party_status.status_slots[4].frame.visible)
    hud.party_status.set_effects([])
    hud.control_size = 0.85
    hud._apply_layout(tablet, tablet)
    assert(is_equal_approx(hud.canvas.scale.x, 0.85))
    hud.control_size = 1.0
    hud._apply_layout(design, design)
    assert(is_equal_approx(hud.charge_bar.scale.x, 1.3))
    assert(is_equal_approx(hud.charge_track.size.x, 160.0 * 1.3))
    hud.charge_bar.begin_progress(null)
    hud.charge_bar.update_progress(0.5)
    assert(is_equal_approx(hud.charge_fill.size.x, hud.charge_track.size.x * 0.5))
    hud._set_axis_actions(Vector2(0.9, -0.2))
    assert(Input.is_action_pressed("qa_right") and not Input.is_action_pressed("qa_jump"))
    hud._set_axis_actions(Vector2(0.2, -0.9))
    assert(Input.is_action_pressed("qa_jump"))
    hud._set_axis_actions(Vector2(0.2, 0.9))
    assert(Input.is_action_pressed("qa_crouch") and not Input.is_action_pressed("qa_jump"))
    hud._set_axis_actions(Vector2.ZERO)
    var attack_center: Vector2 = hud.bases.attack.get_rect().get_center() + hud.right_controls.position
    var move_center: Vector2 = hud.bases.move.get_rect().get_center()
    hud.begin_pointer(11, move_center)
    hud.move_pointer(11, move_center + Vector2(37.7, 0))
    assert(is_equal_approx(Input.get_action_strength("qa_right"), 0.5))
    hud.begin_pointer(12, attack_center)
    assert(hud.owners.get(12, "") == "attack")
    hud.move_pointer(12, attack_center + Vector2(0, 125))
    assert(scene.attack_pointer_aim.is_equal_approx(Vector2.DOWN))
    hud.end_pointer(12, attack_center)
    assert(Input.is_action_pressed("qa_right") and not Input.is_action_pressed("qa_attack"))
    hud.end_pointer(11, move_center)
    var skill_center: Vector2 = hud.slots[1].frame.get_rect().get_center() + hud.right_controls.position
    hud.begin_pointer(13, skill_center)
    assert(hud.owners.get(13, "") == "skill1")
    hud.end_pointer(13, skill_center)
    var dash_center: Vector2 = hud.buttons.dash.frame.get_rect().get_center() + hud.right_controls.position
    hud.begin_pointer(14, dash_center)
    assert(hud.owners.get(14, "") == "dash")
    hud.cancel_pointer_inputs()
    var revive_center: Vector2 = hud.buttons.revive.frame.get_rect().get_center() + hud.right_controls.position
    hud.revive_group.hide()
    hud._apply_layout(design, design)
    hud.begin_pointer(15, revive_center)
    assert(hud.owners.get(15, "") != "revive" and not Input.is_action_pressed("qa_ally_revive"))
    hud.end_pointer(15, revive_center)
    hud.revive_group.show()
    hud._apply_layout(design, design)
    assert((hud.bases.attack.get_rect().get_center() + hud.right_controls.position).is_equal_approx(attack_center))
    hud.begin_pointer(15, revive_center)
    assert(hud.owners.get(15, "") == "revive" and Input.is_action_pressed("qa_ally_revive"))
    hud.end_pointer(15, revive_center)
    assert(not Input.is_action_pressed("qa_ally_revive"))
    scene.queue_free()
    await process_frame
    for character_name in ["Rogue", "Archer", "Paladin", "Priest", "FireMage", "FrostMage", "ArcaneMage"]:
        var class_scene: Node = load("res://tests/fixtures/class_qa/%sSkillQA.tscn" % character_name).instantiate()
        root.add_child(class_scene)
        current_scene = class_scene
        await process_frame
        var class_hud = class_scene.get_node("SkillHUD")
        var point: Vector2 = class_hud.slots[0].frame.get_rect().get_center() + class_hud.right_controls.position
        class_hud.begin_pointer(20, point)
        assert(class_hud.owners.get(20, "") == "skill0", character_name)
        class_hud.end_pointer(20, point)
        if character_name == "Archer":
            var control_icon: TextureRect = class_hud.slots[0].icon
            var ammo_label: Label = class_hud.ammo_label
            assert(ammo_label.get_theme_font_size("font_size") == 16)
            assert(class_hud.slots[0].frame.get_rect().encloses(ammo_label.get_rect()))
            for presentation in [["", "Kick"], ["bow_hold", "Bow Arrow"], ["", "Kick"]]:
                class_scene.transition = presentation[0]
                class_hud.refresh_presentation()
                var resource := "res://assets/ui/phase2/Archer/%s.png" % presentation[1]
                assert(control_icon.texture.resource_path == resource)
                assert(control_icon.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST)
                assert(control_icon.texture.get_image().get_used_rect() == Rect2i(0, 0, 16, 16))
                assert(class_hud.ammo_label.text == str(class_scene.arrows))
        class_scene.queue_free()
        await process_frame
    var match_view := MatchView.new()
    root.add_child(match_view)
    var lan_scene := preload("res://tests/fixtures/class_qa/WarriorSkillQA.tscn").instantiate()
    lan_scene.lan_match = match_view
    lan_scene.process_mode = Node.PROCESS_MODE_DISABLED
    root.add_child(lan_scene)
    await process_frame
    var lan_hud := lan_scene.get_node("SkillHUD")
    var latency: Label = lan_hud.latency_label
    assert(latency.text == "–" and latency.accessibility_name.contains("Highest round-trip latency among guests"))
    for reading in [[99, "7fdf83"], [100, "f4cf65"], [199, "f4cf65"], [200, "ff7874"], [12, "7fdf83"], [0, "b3aaa2"]]:
        var sample: int = reading[0]
        match_view.session.sample = sample
        lan_hud._update_latency()
        assert(latency.get_theme_color("font_color") == Color(reading[1]))
        assert(latency.text == ("%d ms" % sample if sample > 0 else "–"))
    match_view.session.host = false
    match_view.session.sample = 99
    lan_hud._update_latency()
    assert(latency.accessibility_name.contains("Round-trip latency to the host"))
    for size: Rect2 in [design, wide, narrow, Rect2(140, 0, 1280, 665)]:
        lan_hud._apply_layout(wide if size.position.x > 0 else size, size)
        var latency_rect := latency.get_global_rect()
        assert(size.encloses(latency_rect))
        assert(not latency_rect.intersects(lan_hud.bases.move.get_global_rect()))
        assert(is_equal_approx(latency_rect.position.x - size.position.x, size.end.y - latency_rect.end.y))
    lan_scene.free()
    match_view.free()
    print("MOBILE_MOVEMENT_HUD_OK")
    quit()

func check_safe_layout(hud: Node, view: Rect2, safe: Rect2) -> void:
    hud._apply_layout(view, safe)
    var weapon: Rect2 = hud.slots[0].frame.get_global_rect()
    var above: Rect2 = hud.slots[1].frame.get_global_rect()
    var upper_left: Rect2 = hud.slots[2].frame.get_global_rect()
    var upper_right: Rect2 = hud.slots[3].frame.get_global_rect()
    assert(is_equal_approx(weapon.position.y - above.end.y, upper_right.position.x - upper_left.end.x))
    var factor: float = hud.canvas.scale.x
    var safe_canvas := Rect2((safe.position - Vector2(hud.canvas.position)) / factor, safe.size / factor)
    var move: Rect2 = hud.bases.move.get_rect()
    var attack: Rect2 = hud.bases.attack.get_rect()
    attack.position += hud.right_controls.position
    var cancel: Rect2 = hud.CANCEL_FOOTPRINT
    cancel.position += hud.cancel_control.position
    var charge: Rect2 = hud.charge_bar.get_global_rect().merge(hud.charge_icon.get_parent().get_global_rect())
    var right_edge: float = hud.right_controls.position.x + hud.buttons.revive.frame.get_rect().end.x
    assert(safe_canvas.end.x - right_edge >= 47.0 - 0.01)
    assert(safe_canvas.end.y - attack.end.y >= 55.0 - 0.01)
    assert(safe_canvas.grow(0.01).encloses(move) and safe_canvas.grow(0.01).encloses(attack))
    assert(safe_canvas.grow(0.01).encloses(cancel) and not cancel.intersects(attack))
    assert(safe.grow(0.01).encloses(charge))
    assert(not charge.intersects(hud.bases.move.get_global_rect()) and not charge.intersects(hud.bases.attack.get_global_rect()))
    for button in hud.buttons.values():
        var bounds: Rect2 = button.frame.get_rect()
        bounds.position += hud.right_controls.position
        assert(safe_canvas.grow(0.01).encloses(bounds) and not bounds.intersects(move) and not bounds.intersects(cancel))
        assert(not charge.intersects(button.frame.get_global_rect()), "The skill charge bar must stay clear of combat buttons.")
