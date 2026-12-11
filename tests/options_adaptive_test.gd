extends SceneTree

func _initialize() -> void:
    run.call_deferred()

func run() -> void:
    root.size = Vector2i(1584, 720)
    var scene = load("res://options_preview.tscn").instantiate()
    scene.settings_path = "user://options_adaptive_test_%d.cfg" % Time.get_ticks_usec()
    var original_cap := Engine.max_fps
    var legacy := ConfigFile.new()
    legacy.set_value("audio", "Music", 0.80)
    legacy.set_value("player", "name", "Legacy")
    legacy.set_value("custom", "preserve", true)
    assert(legacy.save(scene.settings_path) == OK)
    root.add_child(scene)
    await process_frame
    var panel: Panel = scene.options_panel
    var body := panel.get_node("SettingsBody")
    var framerate: HSlider = body.get_node("MaxFramerateSlider")
    var framerate_readout: Label = body.get_node("MaxFramerateValue")
    var opacity := body.get_node_or_null("HudOpacitySlider") as HSlider
    assert(opacity != null, "Main Options must expose HUD Opacity.")
    var opacity_readout: Label = body.get_node("HudOpacityValue")
    assert(opacity.position.x == framerate.position.x and opacity.size == framerate.size)
    assert(opacity.get_theme_icon("grabber_highlight") != opacity.get_theme_icon("grabber"),
        "HUD Opacity must have a distinct focused handle.")
    assert(opacity.min_value == 0.25 and opacity.max_value == 1.0 and opacity.step == 0.01)
    assert(is_equal_approx(opacity.value, 0.70) and opacity_readout.text == "70%")
    opacity.grab_focus()
    _send_action("ui_right")
    assert(is_equal_approx(opacity.value, 0.71) and opacity_readout.text == "71%")
    panel.get_node("X").grab_focus()
    for slider_name in ["MusicSlider", "SFXSlider"]:
        var audio_slider: HSlider = body.get_node(slider_name)
        assert(framerate.position.x == audio_slider.position.x and framerate.size == audio_slider.size)
    assert(framerate_readout.position.x < framerate.position.x)
    assert(framerate_readout.horizontal_alignment == HORIZONTAL_ALIGNMENT_LEFT)
    assert(framerate.min_value == 30 and framerate.max_value == 120 and framerate.step == 1)
    assert(framerate.value == 120 and Engine.max_fps == 120 and framerate_readout.text == "FPS 120")
    var options_button: Button = scene.content.get_node("Options")
    assert(options_button.visible and options_button.focus_mode == Control.FOCUS_NONE)
    assert(root.gui_get_focus_owner() == panel.get_node("X"))
    _send_action("ui_focus_prev")
    assert(root.gui_get_focus_owner() == panel.get_node("Apply"))
    _send_action("ui_focus_next")
    assert(root.gui_get_focus_owner() == panel.get_node("X"))
    var cloth: TextureRect = scene.cloth
    assert(cloth.visible)
    for size in [Vector2i(1584, 720), Vector2i(1280, 720), Vector2i(1024, 768), Vector2i(960, 540)]:
        root.size = size
        await process_frame
        scene._layout()
        await process_frame
        var viewport := Rect2(Vector2.ZERO, root.get_visible_rect().size)
        assert(viewport.grow(1.0).encloses(panel.get_global_rect()))
        assert(panel.get_global_rect().get_center().distance_to(viewport.get_center()) < 1.0)
    root.size = Vector2i(1584, 720)
    await process_frame
    for safe in [Rect2(0, 0, 1584, 720), Rect2(45, 12, 1494, 690), Rect2(0, 0, 1584, 400)]:
        scene._apply_layout(safe)
        await process_frame
        var panel_rect := panel.get_global_rect()
        assert(safe.grow(1.0).encloses(panel_rect))
        assert(panel_rect.get_center().distance_to(safe.get_center()) < 1.0)
        assert(panel_rect.encloses(body.get_node("PlayerName").get_global_rect()))
        assert(panel_rect.encloses(framerate.get_global_rect()))
        assert(panel_rect.encloses(opacity.get_global_rect()))
        assert(not opacity.get_global_rect().intersects(opacity_readout.get_global_rect()))
        assert(not framerate.get_global_rect().intersects(framerate_readout.get_global_rect()))
    var full := root.get_visible_rect()
    scene._apply_layout(full)
    var menu_transform: Transform2D = scene.content.get_global_transform()
    var keyboard_safe := Rect2(full.position, Vector2(full.size.x, full.size.y * 0.5))
    scene._apply_layout(full, keyboard_safe)
    assert(scene.content.get_global_transform().is_equal_approx(menu_transform))
    assert(keyboard_safe.encloses(panel.get_global_rect()))
    assert(panel.get_global_rect().encloses(panel.get_node("Apply").get_global_rect()))
    scene._apply_layout(full)
    framerate.value = 30
    assert(Engine.max_fps == 30 and framerate_readout.text == "FPS 30")
    framerate.grab_focus()
    _send_action("ui_right")
    assert(framerate.value == 31 and Engine.max_fps == 31)
    framerate.value = 96
    assert(Engine.max_fps == 96 and framerate_readout.text == "FPS 96")
    var name_field: LineEdit = body.get_node("PlayerName")
    var music: HSlider = body.get_node("MusicSlider")
    music.value = 0.37
    var audio_settings := ConfigFile.new()
    assert(audio_settings.load(scene.settings_path) == OK)
    assert(is_equal_approx(float(audio_settings.get_value("audio", "Music")), 0.37))
    assert(audio_settings.get_value("video", "max_fps") == 96)
    assert(is_equal_approx(float(audio_settings.get_value("ui", "hud_opacity")), 0.71))
    assert(audio_settings.get_value("custom", "preserve") == true)
    name_field.text = ""
    panel.get_node("Apply").pressed.emit()
    assert(scene.page == "main")
    assert(audio_settings.load(scene.settings_path) == OK and audio_settings.get_value("player", "name") == "Player")
    scene.show_page("options")
    panel = scene.options_panel
    panel.get_node("SettingsBody/PlayerName").text = "Test player"
    panel.get_node("Apply").pressed.emit()
    assert(scene.page == "main")
    assert(root.gui_get_focus_owner() == options_button)
    var settings := ConfigFile.new()
    assert(settings.load(scene.settings_path) == OK)
    assert(settings.get_value("player", "name") == "Testplayer")
    scene.show_page("options")
    panel = scene.options_panel
    panel.get_node("SettingsBody/PlayerName").text = "Discard this"
    var outside: Button = scene.content.get_node("Multiplayer")
    for pressed in [true, false]:
        var event := InputEventMouseButton.new()
        event.button_index = MOUSE_BUTTON_LEFT
        event.position = outside.get_global_rect().get_center()
        event.pressed = pressed
        root.push_input(event, true)
    assert(scene.page == "options")
    _send_action("ui_cancel")
    assert(scene.page == "main" and scene.get_node_or_null("OptionsOverlay") == null)
    assert(root.gui_get_focus_owner() == options_button)
    assert(not root.get_node("HUDTransition").active)
    assert(settings.load(scene.settings_path) == OK)
    assert(settings.get_value("player", "name") == "Testplayer")
    var settings_path: String = scene.settings_path
    scene.free()
    Engine.max_fps = 120
    var reopened := load("res://options_preview.tscn").instantiate() as Control
    reopened.settings_path = settings_path
    root.add_child(reopened)
    var saved_slider: HSlider = reopened.options_panel.get_node("SettingsBody/MaxFramerateSlider")
    assert(saved_slider.value == 96 and Engine.max_fps == 96)
    assert(is_equal_approx(reopened.options_panel.get_node("SettingsBody/HudOpacitySlider").value, 0.71))
    reopened.show_page("main")
    assert(settings.load(settings_path) == OK)
    settings.set_value("video", "max_fps", 48)
    settings.set_value("ui", "hud_opacity", 0.42)
    assert(settings.save(settings_path) == OK)
    reopened.show_page("options")
    var reopened_body: Control = reopened.options_panel.get_node("SettingsBody")
    assert(reopened_body.get_node("MaxFramerateSlider").value == 48)
    assert(is_equal_approx(reopened_body.get_node("HudOpacitySlider").value, 0.42))
    settings.set_value("custom", "changed_while_open", "keep")
    assert(settings.save(settings_path) == OK)
    reopened_body.get_node("SFXSlider").value = 0.41
    reopened_body.get_node("PlayerName").text = "Updated"
    reopened.options_panel.get_node("Apply").pressed.emit()
    assert(settings.load(settings_path) == OK)
    assert(settings.get_value("video", "max_fps") == 48)
    assert(is_equal_approx(float(settings.get_value("ui", "hud_opacity")), 0.42))
    assert(settings.get_value("player", "name") == "Updated" and settings.get_value("custom", "preserve"))
    assert(settings.get_value("custom", "changed_while_open") == "keep")
    assert(is_equal_approx(float(settings.get_value("audio", "SFX")), 0.41))
    settings.set_value("video", "max_fps", "invalid")
    settings.set_value("ui", "hud_opacity", 0.0)
    assert(settings.save(settings_path) == OK)
    reopened.show_page("options")
    assert(reopened.options_panel.get_node("SettingsBody/MaxFramerateSlider").value == 120)
    assert(reopened.options_panel.get_node("SettingsBody/HudOpacitySlider").value == 0.25)
    reopened.free()
    Engine.max_fps = original_cap
    assert(DirAccess.remove_absolute(ProjectSettings.globalize_path(settings_path)) == OK)
    await create_timer(0.25).timeout
    print("OPTIONS_ADAPTIVE_OK")
    quit()

func _send_action(action: String) -> void:
    for pressed in [true, false]:
        var event := InputEventAction.new()
        event.action = action
        event.pressed = pressed
        root.push_input(event, true)
