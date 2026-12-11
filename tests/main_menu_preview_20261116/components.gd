extends "res://tests/ui_asset_preview_20261116/preview.gd"

func _ready() -> void:
    super._ready()
    status.hide()
    var normal := make_style(BUTTON_PATH, Rect2(133, 142, 1907, 436), 95, 80)
    var panel_style := make_style(PANEL_PATH, Rect2(59, 90, 1656, 706), 100, 85)
    var panel := Panel.new()
    panel.position = Vector2(785, 120)
    panel.size = Vector2(1650, 1450)
    panel.scale = Vector2(0.25, 0.25)
    panel.add_theme_stylebox_override("panel", panel_style)
    add_child(panel)
    var label := Label.new()
    label.text = "BUTTON STATES"
    label.position = Vector2(280, 65)
    label.add_theme_font_size_override("font_size", 100)
    label.add_theme_color_override("font_color", Color(1.0, 0.89, 0.70))
    panel.add_child(label)
    var focused: Button
    for i in range(4):
        var button := Button.new()
        button.text = ["Normal", "Pressed", "Focused", "Disabled"][i]
        button.position = Vector2(210, 265 + 265 * i)
        button.size = Vector2(1230, 205)
        button.add_theme_stylebox_override("normal", normal)
        button.add_theme_stylebox_override("hover", normal)
        var pressed: StyleBoxTexture = normal.duplicate()
        pressed.modulate_color = Color(0.72, 0.72, 0.72, 1)
        button.add_theme_stylebox_override("pressed", pressed)
        var disabled: StyleBoxTexture = normal.duplicate()
        disabled.modulate_color = Color(0.48, 0.48, 0.48, 0.85)
        button.add_theme_stylebox_override("disabled", disabled)
        var focus := StyleBoxFlat.new()
        focus.bg_color = Color(0, 0, 0, 0)
        focus.border_color = Color(1.0, 0.85, 0.54, 1.0)
        focus.set_border_width_all(7)
        button.add_theme_stylebox_override("focus", focus)
        button.add_theme_font_size_override("font_size", 95)
        button.add_theme_color_override("font_color", Color(1.0, 0.89, 0.70))
        button.add_theme_color_override("font_disabled_color", Color(0.66, 0.61, 0.55))
        panel.add_child(button)
        if i == 1:
            button.toggle_mode = true
            button.button_pressed = true
            button.focus_mode = Control.FOCUS_NONE
        elif i == 2:
            focused = button
        elif i == 3:
            button.disabled = true
    focused.grab_focus.call_deferred()
    if OS.get_cmdline_user_args().has("--component-smoke"):
        capture.call_deferred(focused)

func capture(focused: Button) -> void:
    await get_tree().create_timer(0.5).timeout
    await RenderingServer.frame_post_draw
    var image := get_viewport().get_texture().get_image()
    var error := image.save_png("res://tests/main_menu_preview_20261116/components.png")
    print("COMPONENT_CHECK panels=2 buttons=6 focused=", focused.has_focus(), " capture_result=", error)
    get_tree().quit(0 if error == OK and focused.has_focus() else 1)
