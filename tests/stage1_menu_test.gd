extends SceneTree

func _initialize() -> void:
    call_deferred("run")

func run() -> void:
    var original_cap := Engine.max_fps
    var settings_path := "user://stage1_menu_test_%d.cfg" % Time.get_ticks_usec()
    var config := ConfigFile.new()
    config.set_value("video", "max_fps", 72)
    config.set_value("ui", "hud_opacity", 0.53)
    config.set_value("player", "name", "Forest")
    assert(config.save(settings_path) == OK)
    var stage = await _make_stage(settings_path)
    var overlay = stage.player.get_node("InGameOverlay")
    var skill_hud = stage.player.get_node("SkillHUD")
    var encounter = stage.player.get_node("EncounterQA")
    var launcher: Button = overlay.launcher.get_node("MenuButton")
    var launcher_alpha: float = overlay.launcher.get_child(0).modulate.a
    _click(launcher)
    assert(paused and overlay.current_view == "menu")
    _click(_button(overlay, "Options"))
    var fps := overlay.modal.find_child("MaxFramerateSlider", true, false) as HSlider
    var opacity := overlay.modal.find_child("HudOpacitySlider", true, false) as HSlider
    var control_size := overlay.modal.find_child("ControlSizeSlider", true, false) as HSlider
    assert(fps != null and opacity != null and control_size != null)
    assert(is_equal_approx(control_size.value, 1.0) and control_size.get_parent().get_node("Value").text == "Auto")
    assert(paused and Engine.max_fps == 72 and fps.value == 72)
    assert(is_equal_approx(opacity.value, 0.53) and is_equal_approx(skill_hud.hud.modulate.a, 0.53))
    assert(is_equal_approx(encounter.panel.get_parent().modulate.a, 0.53))
    for slider in [overlay.music_slider, overlay.sound_slider, fps, opacity, control_size]:
        assert(slider.editable and slider.size == fps.size)
        assert(slider.get_theme_icon("grabber_highlight") != slider.get_theme_icon("grabber"),
            "In-game sliders must have a distinct focused handle.")
        assert(slider.get_parent().position.x == fps.get_parent().position.x)

    assert(root.gui_get_focus_owner() == overlay.music_slider)
    _send_action("ui_focus_next")
    assert(root.gui_get_focus_owner() == overlay.sound_slider)
    _send_action("ui_focus_next")
    assert(root.gui_get_focus_owner() == fps)
    _send_action("ui_right")
    assert(fps.value == 73 and Engine.max_fps == 73)
    _send_action("ui_focus_next")
    assert(root.gui_get_focus_owner() == opacity)
    _send_action("ui_left")
    assert(is_equal_approx(opacity.value, 0.52) and is_equal_approx(skill_hud.hud.modulate.a, 0.52))

    _send_action("ui_focus_next")
    assert(root.gui_get_focus_owner() == control_size)
    control_size.value = 1.15
    assert(is_equal_approx(skill_hud.control_size, 1.15))
    assert(control_size.get_parent().get_node("Value").text == "115%")
    encounter.panel.modulate.a = 0.4
    fps.value = 96
    opacity.value = 0.25
    assert(Engine.max_fps == 96 and paused)
    assert(fps.get_parent().get_node("Value").text == "96")
    assert(opacity.get_parent().get_node("Value").text == "25%")
    assert(is_equal_approx(skill_hud.hud.modulate.a, 0.25))
    assert(is_equal_approx(encounter.panel.get_parent().modulate.a, 0.25))
    assert(is_equal_approx(encounter.panel.modulate.a, 0.4))
    assert(is_equal_approx(overlay.launcher.get_child(0).modulate.a, launcher_alpha))
    assert(config.load(settings_path) == OK and config.get_value("video", "max_fps") == 96)
    assert(config.get_value("ui", "hud_opacity") == 0.25 and config.get_value("player", "name") == "Forest")

    assert(is_equal_approx(config.get_value("ui", "control_size"), 1.15))
    for size in [Vector2i(1584, 720), Vector2i(960, 540), Vector2i(1024, 768)]:
        root.size = size
        await process_frame
        overlay.resize_canvas()
        var panel: Panel = fps.get_parent().get_parent()
        var bounds := panel.get_global_rect()
        assert(root.get_visible_rect().grow(1.0).encloses(bounds))
        for row in [overlay.music_slider, overlay.sound_slider, fps, opacity, control_size]:
            assert(bounds.encloses(row.get_global_rect()))
            assert(bounds.encloses(row.get_parent().get_node("Value").get_global_rect()))
        assert(bounds.encloses(_button(overlay, "Back").get_global_rect()))

    var inset := Rect2(90, 38, 1000, 730)
    encounter._apply_panel_layout(inset)
    assert(inset.encloses(encounter.panel.get_global_rect()))
    assert(encounter.panel.position.x > inset.position.x and is_equal_approx(encounter.panel.position.y, inset.position.y))
    var wave_art: TextureRect = encounter.wave_background
    assert(is_equal_approx(wave_art.get_global_rect().position.y, inset.position.y))
    assert(wave_art.texture is AtlasTexture and wave_art.texture.region.position.y > 0.0)
    _click(_button(overlay, "Back"))
    assert(paused and root.gui_get_focus_owner() == _button(overlay, "Options"))
    _click(_button(overlay, "Resume"))
    assert(not paused and overlay.current_view.is_empty())
    assert(is_equal_approx(skill_hud.hud.modulate.a, 0.25))
    _click(launcher)
    _click(_button(overlay, "Options"))
    assert(overlay.modal.find_child("HudOpacitySlider", true, false).value == 0.25)
    _send_action("ui_cancel")
    assert(root.gui_get_focus_owner() == _button(overlay, "Options"))
    _send_action("ui_cancel")
    assert(not paused and overlay.current_view.is_empty())
    stage.free()
    await process_frame

    stage = await _make_stage(settings_path)
    overlay = stage.player.get_node("InGameOverlay")
    assert(Engine.max_fps == 96 and is_equal_approx(stage.player.get_node("SkillHUD").hud.modulate.a, 0.25))
    assert(is_equal_approx(stage.player.get_node("SkillHUD").control_size, 1.15))
    var block_events: Array[bool] = []
    overlay.overlay_changed.connect(func(open: bool): block_events.append(open))
    for role in ["host", "guest"]:
        assert(overlay.configure_session(role))
        _click(overlay.launcher.get_node("MenuButton"))
        _click(_button(overlay, "Options"))
        assert(not paused and overlay.current_view == "audio" and block_events.back())
        assert(overlay.modal.find_child("MaxFramerateSlider", true, false).value == 96)
        assert(overlay.modal.find_child("HudOpacitySlider", true, false).value == 0.25)
        _send_action("ui_cancel")
        _send_action("ui_cancel")
        assert(not paused and not block_events.back())
    assert(block_events == [true, false, true, false])
    stage.free()
    Engine.max_fps = original_cap
    assert(DirAccess.remove_absolute(ProjectSettings.globalize_path(settings_path)) == OK)
    print("STAGE1_MENU_OK")
    quit()

func _make_stage(settings_path: String) -> Node:
    var stage := load("res://scenes/stages/ancient_forest/Stage1QA.tscn").instantiate() as Node
    stage.set("ui_settings_path", settings_path)
    root.add_child(stage)
    await process_frame
    assert(stage.activate_character(0))
    await process_frame
    return stage

func _button(overlay: Node, caption: String) -> Button:
    for child in overlay.modal.get_children():
        if child is Panel:
            for control in child.get_children():
                if control is Button and control.text == caption:
                    return control
    return null

func _click(button: Button) -> void:
    for pressed in [true, false]:
        var event := InputEventMouseButton.new()
        event.button_index = MOUSE_BUTTON_LEFT
        event.position = button.get_global_rect().get_center()
        event.pressed = pressed
        root.push_input(event, true)

func _send_action(action: String) -> void:
    for pressed in [true, false]:
        var event := InputEventAction.new()
        event.action = action
        event.pressed = pressed
        root.push_input(event, true)
