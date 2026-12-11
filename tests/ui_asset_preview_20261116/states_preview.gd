extends Control

# Local test only. Sources are read without changing their pixels.
const BUTTON_PATH := "C:/Users/Valhaimerd/Desktop/resources/icons and layouts/UI Assets/Shared/Button/Leather Button Normal Source.png"
const PANEL_PATH := "C:/Users/Valhaimerd/Desktop/resources/icons and layouts/UI Assets/Shared/Panel/Leather Panel Source.png"
const CAPTURE_DIR := "res://tests/ui_asset_preview_20261116/"
const SCALE := 0.25
var normal_button: Button
var focus_button: Button
var disabled_button: Button
var normal_presses := 0
var keyboard_presses := 0
var disabled_presses := 0
var status: Label

func make_style(path: String, region: Rect2, margin_x: float, margin_y: float) -> StyleBoxTexture:
    var img := Image.load_from_file(path)
    assert(img != null and not img.is_empty(), "Missing approved source: " + path)
    var atlas := AtlasTexture.new()
    atlas.atlas = ImageTexture.create_from_image(img)
    atlas.region = region
    var style := StyleBoxTexture.new()
    style.texture = atlas
    style.texture_margin_left = margin_x
    style.texture_margin_right = margin_x
    style.texture_margin_top = margin_y
    style.texture_margin_bottom = margin_y
    return style

func make_panel(at: Vector2, dimensions: Vector2, style: StyleBoxTexture) -> Panel:
    var panel := Panel.new()
    panel.position = at
    panel.size = dimensions / SCALE
    panel.scale = Vector2.ONE * SCALE
    panel.add_theme_stylebox_override("panel", style)
    add_child(panel)
    return panel

func make_label(parent: Control, text_value: String, at: Vector2, font_size: int) -> Label:
    var label := Label.new()
    label.text = text_value
    label.position = at
    label.mouse_filter = Control.MOUSE_FILTER_IGNORE
    label.add_theme_font_size_override("font_size", font_size)
    label.add_theme_color_override("font_color", Color("f8ddae"))
    parent.add_child(label)
    return label

func make_button(parent: Control, at: Vector2, dimensions: Vector2, text_value: String, normal: StyleBoxTexture) -> Button:
    var button := Button.new()
    button.position = at
    button.size = dimensions
    button.text = text_value
    button.focus_mode = Control.FOCUS_ALL
    button.add_theme_stylebox_override("normal", normal)
    button.add_theme_stylebox_override("hover", normal)
    var pressed: StyleBoxTexture = normal.duplicate()
    pressed.modulate_color = Color(0.72, 0.72, 0.72, 1.0)
    pressed.content_margin_top = 12
    pressed.content_margin_bottom = 0
    button.add_theme_stylebox_override("pressed", pressed)
    var disabled: StyleBoxTexture = normal.duplicate()
    disabled.modulate_color = Color(0.43, 0.43, 0.43, 1.0)
    button.add_theme_stylebox_override("disabled", disabled)
    var focus := StyleBoxFlat.new()
    focus.bg_color = Color(0, 0, 0, 0)
    focus.border_color = Color("ffdb80")
    focus.set_border_width_all(8)
    focus.set_expand_margin_all(12)
    button.add_theme_stylebox_override("focus", focus)
    button.add_theme_color_override("font_color", Color("ffe2b0"))
    button.add_theme_color_override("font_pressed_color", Color("ffe2b0"))
    button.add_theme_color_override("font_disabled_color", Color("ae9c87"))
    button.add_theme_font_size_override("font_size", 88)
    parent.add_child(button)
    return button

func _ready() -> void:
    texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    var bg := ColorRect.new()
    bg.color = Color("10151b")
    bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(bg)
    make_label(self, "LEATHER UI — STATE AND SIZE TEST", Vector2(48, 30), 26)
    var panel_style := make_style(PANEL_PATH, Rect2(59, 90, 1656, 706), 100, 85)
    var button_style := make_style(BUTTON_PATH, Rect2(133, 142, 1907, 436), 95, 80)

    var wide := make_panel(Vector2(48, 106), Vector2(740, 500), panel_style)
    make_label(wide, "BUTTON STATES", Vector2(200, 155), 100)
    make_label(wide, "NORMAL", Vector2(200, 435), 60)
    make_label(wide, "PRESSED", Vector2(1520, 435), 60)
    make_label(wide, "FOCUSED", Vector2(200, 1030), 60)
    make_label(wide, "DISABLED", Vector2(1520, 1030), 60)
    normal_button = make_button(wide, Vector2(200, 545), Vector2(1120, 320), "Singleplayer", button_style)
    var held := make_button(wide, Vector2(1520, 545), Vector2(1120, 320), "Select", button_style)
    held.toggle_mode = true
    held.set_pressed_no_signal(true)
    focus_button = make_button(wide, Vector2(200, 1140), Vector2(1120, 320), "Options", button_style)
    disabled_button = make_button(wide, Vector2(1520, 1140), Vector2(1120, 320), "Unavailable", button_style)
    disabled_button.disabled = true
    normal_button.pressed.connect(func(): normal_presses += 1; status.text = "Singleplayer pressed %d time(s)" % normal_presses)
    focus_button.pressed.connect(func(): keyboard_presses += 1; status.text = "Options activated %d time(s)" % keyboard_presses)
    disabled_button.pressed.connect(func(): disabled_presses += 1)

    var narrow := make_panel(Vector2(818, 106), Vector2(412, 500), panel_style)
    make_label(narrow, "PANEL SIZES", Vector2(185, 155), 92)
    make_label(narrow, "Compact control", Vector2(185, 460), 68)
    make_button(narrow, Vector2(185, 600), Vector2(1260, 280), "Back", button_style)
    make_label(narrow, "Wide control", Vector2(185, 1020), 68)
    make_button(narrow, Vector2(185, 1160), Vector2(1260, 360), "Continue", button_style)
    status = make_label(self, "Use mouse or keyboard to try the buttons.", Vector2(48, 635), 20)
    focus_button.grab_focus.call_deferred()
    if OS.get_cmdline_user_args().has("--verify"):
        verify.call_deferred()

func click_button(button: Button, pressed_value: bool) -> void:
    var event := InputEventMouseButton.new()
    event.button_index = MOUSE_BUTTON_LEFT
    event.pressed = pressed_value
    event.position = button.get_global_rect().get_center()
    event.global_position = event.position
    get_viewport().push_input(event, true)

func move_pointer(button: Button) -> void:
    var motion := InputEventMouseMotion.new()
    motion.position = button.get_global_rect().get_center()
    motion.global_position = motion.position
    get_viewport().push_input(motion, true)

func verify() -> void:
    await get_tree().process_frame
    await get_tree().process_frame
    var focus_ok := get_viewport().gui_get_focus_owner() == focus_button
    await RenderingServer.frame_post_draw
    var window_size := DisplayServer.window_get_size()
    var path := CAPTURE_DIR + "states_%dx%d.png" % [window_size.x, window_size.y]
    var save_error := get_viewport().get_texture().get_image().save_png(path)
    var accept := InputEventAction.new()
    accept.action = "ui_accept"
    accept.pressed = true
    get_viewport().push_input(accept, true)
    await get_tree().process_frame
    accept = InputEventAction.new()
    accept.action = "ui_accept"
    accept.pressed = false
    get_viewport().push_input(accept, true)
    await get_tree().process_frame
    move_pointer(normal_button)
    await get_tree().process_frame
    click_button(normal_button, true)
    await get_tree().process_frame
    var held_ok := normal_button.is_pressed()
    click_button(normal_button, false)
    await get_tree().process_frame
    move_pointer(disabled_button)
    await get_tree().process_frame
    click_button(disabled_button, true)
    click_button(disabled_button, false)
    await get_tree().process_frame
    print("UI_STATE_CHECK window=", window_size, " focus=", focus_ok, " held=", held_ok, " mouse_presses=", normal_presses, " keyboard_presses=", keyboard_presses, " disabled_presses=", disabled_presses, " capture_error=", save_error)
    if not focus_ok or not held_ok or normal_presses != 1 or keyboard_presses != 1 or disabled_presses != 0 or save_error != OK:
        get_tree().quit(1)
    else:
        get_tree().quit(0)
