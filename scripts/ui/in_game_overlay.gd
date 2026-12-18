extends CanvasLayer

## Presentation only: the game/session owner supplies the role and modifier results.
signal overlay_changed(is_open: bool)
signal practice_change_requested
signal quit_requested(role: String)
signal modifier_reveal_closed
signal hud_opacity_changed(opacity: float)
signal control_size_changed(multiplier: float)

const UI_SETTINGS := preload("res://scripts/ui/ui_settings.gd")
@export var show_launcher := true
@export var settings_path := UI_SETTINGS.DEFAULT_PATH

const CANVAS := Vector2(1280, 720)
const SCALE := 0.25
const UI := "res://assets/ui/shared/"
const MENU_IMAGE := "res://assets/ui/hud/Menu Button Source.png"
const GOLD := Color("ffe1aa")
var session_role := "solo"
var practice_class_selection := false
var canvas: Control
var modal: Control
var launcher: Control
var player_hud: CanvasLayer
var modifiers_button: Button
var music_slider: HSlider
var sound_slider: HSlider
var hud_opacity := UI_SETTINGS.DEFAULT_HUD_OPACITY
var control_size := UI_SETTINGS.DEFAULT_CONTROL_SIZE
var notice: Label
var current_view := ""
var paused_by_menu := false
var modifier_data: Array[Dictionary] = []
var modifier_party_size := 0
var reveal_token := 0
var reveal_done := false
var reveal_acknowledged := false
var party_review_cancel: Callable
var font := SystemFont.new()
var textures := {}

func _ready() -> void:
    process_mode = Node.PROCESS_MODE_ALWAYS
    font.font_names = PackedStringArray(["Georgia", "Times New Roman", "serif"])
    ensure_bus("Music")
    ensure_bus("SFX")
    restore_audio()
    var settings := UI_SETTINGS.load_settings(settings_path)
    Engine.max_fps = UI_SETTINGS.read_max_fps(settings)
    hud_opacity = UI_SETTINGS.read_hud_opacity(settings)
    control_size = UI_SETTINGS.read_control_size(settings)
    canvas = Control.new()
    canvas.size = CANVAS
    canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
    canvas.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    add_child(canvas)
    launcher = Control.new()
    launcher.size = CANVAS
    launcher.mouse_filter = Control.MOUSE_FILTER_IGNORE
    canvas.add_child(launcher)
    modal = Control.new()
    modal.size = CANVAS
    modal.mouse_filter = Control.MOUSE_FILTER_IGNORE
    canvas.add_child(modal)
    make_launcher()
    var viewport := get_viewport()
    viewport.size_changed.connect(resize_canvas)
    tree_exiting.connect(viewport.size_changed.disconnect.bind(resize_canvas), CONNECT_ONE_SHOT)
    resize_canvas()

func atlas(path: String, area: Rect2) -> Texture2D:
    var key := path + str(area)
    if textures.has(key):
        return textures[key]
    var original := load(path) as Texture2D
    assert(original != null, "Missing imported UI texture: " + path)
    var result := AtlasTexture.new()
    result.atlas = original
    result.region = area
    textures[key] = result
    return result

func style(path: String, area: Rect2, mx: float, my: float) -> StyleBoxTexture:
    var result := StyleBoxTexture.new()
    result.texture = atlas(path, area)
    result.texture_margin_left = mx
    result.texture_margin_right = mx
    result.texture_margin_top = my
    result.texture_margin_bottom = my
    return result

func panel_style() -> StyleBoxTexture:
    return style(UI + "leather_panel.png", Rect2(59, 90, 1656, 706), 100, 85)

func button_style() -> StyleBoxTexture:
    return style(UI + "leather_button.png", Rect2(133, 142, 1907, 436), 95, 80)

func focus_style() -> StyleBoxFlat:
    var result := StyleBoxFlat.new()
    result.bg_color = Color.TRANSPARENT
    result.border_color = Color("ffdb80")
    result.set_border_width_all(7)
    result.set_expand_margin_all(5)
    return result

func label(parent: Control, words: String, at: Vector2, dimensions: Vector2, font_size: int, center := false) -> Label:
    var result := Label.new()
    result.text = words
    result.position = at
    result.size = dimensions
    result.add_theme_font_override("font", font)
    result.add_theme_color_override("font_color", GOLD)
    result.add_theme_font_size_override("font_size", font_size)
    result.mouse_filter = Control.MOUSE_FILTER_IGNORE
    if center:
        result.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    parent.add_child(result)
    return result

func button(parent: Control, text_value: String, at: Vector2, dimensions: Vector2, callback: Callable) -> Button:
    var result := Button.new()
    preload("res://scripts/ui/ui_sound.gd").bind_button(result)
    result.text = text_value
    result.position = at
    result.size = dimensions
    result.add_theme_font_override("font", font)
    result.add_theme_font_size_override("font_size", 104)
    result.add_theme_color_override("font_color", GOLD)
    var normal := button_style()
    result.add_theme_stylebox_override("normal", normal)
    result.add_theme_stylebox_override("hover", normal)
    var pressed := normal.duplicate() as StyleBoxTexture
    pressed.modulate_color = Color(0.72, 0.72, 0.72, 1)
    result.add_theme_stylebox_override("pressed", pressed)
    result.add_theme_stylebox_override("focus", focus_style())
    result.pressed.connect(callback)
    parent.add_child(result)
    return result

func make_launcher() -> void:
    var background := TextureRect.new()
    background.position = Vector2(245, 16)
    background.size = Vector2(98, 46)
    background.texture = atlas(MENU_IMAGE, Rect2(130, 166, 1513, 553))
    background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    background.stretch_mode = TextureRect.STRETCH_SCALE
    background.modulate = Color(1, 1, 1, 0.7)
    background.mouse_filter = Control.MOUSE_FILTER_IGNORE
    background.visible = show_launcher
    launcher.add_child(background)
    var trigger := Button.new()
    preload("res://scripts/ui/ui_sound.gd").bind_button(trigger)
    trigger.name = "MenuButton"
    trigger.text = "≡  Menu"
    trigger.position = Vector2(245, 16)
    trigger.size = Vector2(98, 46)
    trigger.add_theme_font_override("font", font)
    trigger.add_theme_font_size_override("font_size", 18)
    trigger.add_theme_color_override("font_color", GOLD)
    for n in ["normal", "hover", "pressed"]:
        trigger.add_theme_stylebox_override(n, StyleBoxEmpty.new())
    trigger.add_theme_stylebox_override("focus", focus_style())
    trigger.pressed.connect(open_menu)
    trigger.visible = show_launcher
    launcher.add_child(trigger)
    modifiers_button = Button.new()
    preload("res://scripts/ui/ui_sound.gd").bind_button(modifiers_button)
    modifiers_button.name = "ModifiersButton"
    modifiers_button.text = "Modifiers"
    modifiers_button.position = Vector2(245, 67)
    modifiers_button.size = Vector2(98, 38)
    modifiers_button.add_theme_font_override("font", font)
    modifiers_button.add_theme_font_size_override("font_size", 16)
    modifiers_button.add_theme_color_override("font_color", GOLD)
    var small := StyleBoxFlat.new()
    small.bg_color = Color("34211c")
    small.border_color = Color("b8884b")
    small.set_border_width_all(2)
    modifiers_button.add_theme_stylebox_override("normal", small)
    modifiers_button.add_theme_stylebox_override("hover", small)
    modifiers_button.add_theme_stylebox_override("focus", focus_style())
    modifiers_button.pressed.connect(show_modifiers)
    modifiers_button.visible = not modifier_data.is_empty()
    launcher.add_child(modifiers_button)

func bind_player_hud(hud: CanvasLayer, encounter: CanvasLayer) -> void:
    player_hud = hud
    control_size_changed.connect(hud.set_control_size)
    hud_opacity_changed.connect(hud.set_hud_opacity)
    hud_opacity_changed.connect(encounter.set_hud_opacity)
    hud.set_control_size(control_size)
    hud.set_hud_opacity(hud_opacity)
    encounter.set_hud_opacity(hud_opacity)
    position_player_launcher.call_deferred()

func position_player_launcher() -> void:
    if not is_instance_valid(player_hud) or not is_instance_valid(player_hud.party_status):
        return
    if player_hud.party_status.party_rows.is_empty():
        return
    var row: Control = player_hud.party_status.party_rows[0].row
    var row_transform := row.get_global_transform_with_canvas()
    var right_edge := row_transform * Vector2(row.size.x + 10.0, 0.0)
    var local := launcher.get_global_transform_with_canvas().affine_inverse() * right_edge
    var background := launcher.get_child(0) as TextureRect
    var menu_button := launcher.get_node("MenuButton") as Button
    background.position = local
    menu_button.position = local
    background.size = Vector2(98, 46) * 1.2
    menu_button.size = background.size
    menu_button.add_theme_font_size_override("font_size", 22)

func resize_canvas() -> void:
    var view := get_viewport().get_visible_rect().size
    var factor := minf(view.x / CANVAS.x, view.y / CANVAS.y)
    canvas.scale = Vector2.ONE * factor
    canvas.position = (view - CANVAS * factor) * 0.5
    var shade := modal.get_node_or_null("ScreenDimmer") as ColorRect
    if shade != null:
        shade.position = -canvas.position / factor
        shade.size = view / factor
    if is_instance_valid(player_hud):
        position_player_launcher.call_deferred()

func configure_session(role: String) -> bool:
    if role not in ["solo", "guest", "host"] or not current_view.is_empty():
        return false
    if role != session_role:
        clear_modifiers()
    session_role = role
    return true

func open_menu() -> void:
    if not current_view.is_empty():
        return
    if session_role == "solo" and not get_tree().paused:
        paused_by_menu = true
        get_tree().paused = true
    show_view("menu")
    overlay_changed.emit(true)

func close_overlay() -> void:
    var was_modifiers := current_view == "modifiers"
    if current_view.is_empty():
        return
    if was_modifiers and not reveal_done:
        return
    reveal_token += 1
    current_view = ""
    clear_modal()
    if paused_by_menu:
        get_tree().paused = false
        paused_by_menu = false
    overlay_changed.emit(false)
    if was_modifiers and not reveal_acknowledged:
        reveal_acknowledged = true
        modifier_reveal_closed.emit()

func clear_modal() -> void:
    for child in modal.get_children():
        modal.remove_child(child)
        child.queue_free()
    music_slider = null
    sound_slider = null
    notice = null

func make_panel(at: Vector2, dimensions: Vector2) -> Panel:
    var shade := ColorRect.new()
    shade.name = "ScreenDimmer"
    var view := get_viewport().get_visible_rect().size
    var factor := canvas.scale.x
    shade.position = -canvas.position / factor
    shade.size = view / factor
    shade.color = Color(0, 0, 0, 0.55)
    shade.mouse_filter = Control.MOUSE_FILTER_STOP
    modal.add_child(shade)
    var result := Panel.new()
    result.position = at
    result.size = dimensions / SCALE
    result.scale = Vector2.ONE * SCALE
    result.add_theme_stylebox_override("panel", panel_style())
    modal.add_child(result)
    return result

func show_view(view: String) -> void:
    var return_from_options := current_view == "audio"
    current_view = view
    clear_modal()
    match view:
        "menu": render_menu(return_from_options)
        "audio": render_audio()
        "confirm": render_confirm()
        "modifiers": render_modifiers()

func render_menu(focus_options: bool) -> void:
    var p := make_panel(Vector2(438, 137), Vector2(404, 446))
    label(p, "Menu", Vector2(0, 130), Vector2(1616, 160), 128, true)
    var resume := button(p, "Resume", Vector2(180, 420), Vector2(1256, 255), close_overlay)
    var options := button(p, "Options", Vector2(180, 775), Vector2(1256, 255), func(): show_view("audio"))
    if practice_class_selection:
        button(p, "Change Class", Vector2(180, 1130), Vector2(1256, 255), func():
            close_overlay()
            practice_change_requested.emit())
    else:
        button(p, "Quit Stage", Vector2(180, 1130), Vector2(1256, 255), func(): show_view("confirm"))
    var focus_target := options if focus_options else resume
    focus_target.grab_focus()

func render_audio() -> void:
    var p := make_panel(Vector2(345, 95), Vector2(590, 530))
    label(p, "Options", Vector2(0, 115), Vector2(2360, 150), 125, true)
    music_slider = make_volume_slider(p, "Music", "Music", 355.0)
    sound_slider = make_volume_slider(p, "Sound", "SFX", 610.0)
    var fps_slider := make_slider(p, "FPS", 865.0, Engine.max_fps, Vector2(UI_SETTINGS.MIN_FPS, UI_SETTINGS.MAX_FPS), 1.0,
        func(value: float) -> String: return str(roundi(value)), set_framerate)
    fps_slider.name = "MaxFramerateSlider"
    fps_slider.accessibility_name = "Max Framerate"
    var opacity_slider := make_slider(p, "HUD Opacity", 1120.0, hud_opacity,
        Vector2(UI_SETTINGS.MIN_HUD_OPACITY, UI_SETTINGS.MAX_HUD_OPACITY), UI_SETTINGS.HUD_OPACITY_STEP,
        UI_SETTINGS.format_percent, set_hud_opacity)
    opacity_slider.name = "HudOpacitySlider"
    var size_slider := make_slider(p, "Control Size", 1375.0, control_size,
        Vector2(UI_SETTINGS.MIN_CONTROL_SIZE, UI_SETTINGS.MAX_CONTROL_SIZE), 0.01,
        func(value: float) -> String: return "Auto" if is_equal_approx(value, UI_SETTINGS.DEFAULT_CONTROL_SIZE) else UI_SETTINGS.format_percent(value),
        set_control_size)
    size_slider.name = "ControlSizeSlider"
    var back := button(p, "Back", Vector2(750, 1650), Vector2(850, 240), func(): show_view("menu"))

    var focus_order: Array[Control] = [music_slider, sound_slider, fps_slider, opacity_slider, size_slider, back]
    for i in range(focus_order.size()):
        var control := focus_order[i]
        control.focus_previous = control.get_path_to(focus_order[posmod(i - 1, focus_order.size())])
        control.focus_next = control.get_path_to(focus_order[(i + 1) % focus_order.size()])
        control.focus_neighbor_top = control.focus_previous
        control.focus_neighbor_bottom = control.focus_next
    music_slider.grab_focus()

func make_volume_slider(parent: Control, title: String, bus_name: String, y: float) -> HSlider:
    var index := AudioServer.get_bus_index(bus_name)
    var value := 0.0 if AudioServer.is_bus_mute(index) else AudioServer.get_bus_volume_linear(index)
    return make_slider(parent, title, y, value, Vector2(0.0, 1.0), 0.01, UI_SETTINGS.format_percent,
        func(volume: float): set_volume(bus_name, volume))

func make_slider(parent: Control, title: String, y: float, value: float, bounds: Vector2,
        step: float, format_value: Callable, on_change: Callable) -> HSlider:
    label(parent, title, Vector2(230, y + 20), Vector2(680, 140), 102)
    var group := Control.new()
    group.position = Vector2(950, y)
    group.size = Vector2(1300, 180)
    group.mouse_filter = Control.MOUSE_FILTER_IGNORE
    parent.add_child(group)
    var track := Panel.new()
    track.position = Vector2(0, 45)
    track.size = Vector2(1000, 95)
    track.mouse_filter = Control.MOUSE_FILTER_IGNORE
    track.add_theme_stylebox_override("panel", style(UI + "slider_track.png", Rect2(64, 274, 2044, 175), 90, 55))
    group.add_child(track)
    var fill := ColorRect.new()
    fill.position = Vector2(35, 82)
    fill.size.y = 22
    fill.color = Color("e5a34e")
    fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
    group.add_child(fill)
    var result := HSlider.new()
    preload("res://scripts/ui/ui_sound.gd").bind_slider(result)
    result.accessibility_name = title
    result.size = Vector2(1000, 180)
    result.min_value = bounds.x
    result.max_value = bounds.y
    result.step = step
    result.value = value
    fill.size.x = 930 * result.ratio
    for n in ["slider", "grabber_area", "grabber_area_highlight"]:
        result.add_theme_stylebox_override(n, StyleBoxEmpty.new())
    if not textures.has("slider_knob"):
        var source := load(UI + "slider_handle.png") as Texture2D
        var image := source.get_image().get_region(Rect2i(320, 238, 672, 721))
        image.resize(145, 155, Image.INTERPOLATE_NEAREST)
        textures["slider_knob"] = ImageTexture.create_from_image(image)
        image.adjust_bcs(1.8, 1.0, 1.0)
        textures["slider_knob_highlight"] = ImageTexture.create_from_image(image)
    result.add_theme_icon_override("grabber", textures["slider_knob"])
    result.add_theme_icon_override("grabber_highlight", textures["slider_knob_highlight"])
    result.add_theme_icon_override("grabber_disabled", textures["slider_knob"])
    group.add_child(result)
    var value_label := label(group, format_value.call(result.value), Vector2(1010, 38), Vector2(260, 130), 75)
    value_label.name = "Value"
    result.value_changed.connect(func(amount: float):
        fill.size.x = 930 * result.ratio
        value_label.text = format_value.call(amount)
        on_change.call(amount)
    )
    return result

func render_confirm() -> void:
    var p := make_panel(Vector2(350, 210), Vector2(580, 300))
    label(p, "Quit Stage?", Vector2(0, 125), Vector2(2320, 150), 125, true)
    var message := "The current attempt will be lost."
    if session_role == "host":
        message = "Ending the session removes everyone.\nThe current attempt will be lost."
    elif session_role == "guest":
        message = "Leave the session and current attempt?"
    label(p, message, Vector2(120, 350), Vector2(2080, 220), 72, true)
    notice = label(p, "", Vector2(120, 590), Vector2(2080, 110), 64, true)
    button(p, "Cancel", Vector2(200, 795), Vector2(850, 250), func(): show_view("menu"))
    button(p, "Quit Stage", Vector2(1260, 795), Vector2(850, 250), request_quit)

func request_quit() -> void:
    if get_signal_connection_list("quit_requested").is_empty():
        notice.text = "Stage exit is not connected yet."
        return
    quit_requested.emit(session_role)

func set_modifiers(items: Array[Dictionary], player_count: int) -> bool:
    if session_role == "solo" or current_view == "modifiers" or player_count < 2 or player_count > 4 or items.size() != player_count:
        return false
    var seen := {}
    for item in items:
        var id := str(item.get("id", "")).strip_edges()
        if id.is_empty() or str(item.get("name", "")).strip_edges().is_empty() or str(item.get("description", "")).strip_edges().is_empty() or seen.has(id):
            return false
        seen[id] = true
    modifier_data = items.duplicate(true)
    modifier_party_size = player_count
    reveal_done = false
    reveal_acknowledged = false
    if is_instance_valid(modifiers_button):
        modifiers_button.visible = true
    return true

func clear_modifiers() -> void:
    modifier_data.clear()
    modifier_party_size = 0
    if is_instance_valid(modifiers_button):
        modifiers_button.visible = false
    if current_view == "modifiers":
        reveal_done = true
        reveal_acknowledged = true
        close_overlay()

func show_modifiers() -> void:
    if modifier_data.is_empty() or not current_view.is_empty():
        return
    reveal_done = false
    show_view("modifiers")
    overlay_changed.emit(true)

func render_modifiers() -> void:
    var p := make_panel(Vector2(315, 136), Vector2(650, 448))
    label(p, "Shared Modifiers", Vector2(0, 100), Vector2(2600, 150), 120, true)
    var scroll := ScrollContainer.new()
    scroll.position = Vector2(130, 330)
    scroll.size = Vector2(2340, 1000)
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    p.add_child(scroll)
    var rows := VBoxContainer.new()
    rows.custom_minimum_size.x = 2280
    rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    rows.add_theme_constant_override("separation", 32)
    scroll.add_child(rows)
    var entries: Array[Dictionary] = []
    for i in range(modifier_data.size()):
        var item := modifier_data[i]
        var slot := PanelContainer.new()
        slot.custom_minimum_size = Vector2(2250, 195)
        var row_style := button_style()
        row_style.content_margin_left = 100
        row_style.content_margin_right = 100
        row_style.content_margin_top = 35
        row_style.content_margin_bottom = 35
        slot.add_theme_stylebox_override("panel", row_style)
        rows.add_child(slot)
        var entry := label(slot, "...", Vector2.ZERO, Vector2.ZERO, 68)
        entry.custom_minimum_size = Vector2(2050, 100)
        entry.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
        entry.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        entries.append({"label": entry, "text": str(item["name"]) + " — " + str(item["description"])})
    var can_cancel := party_review_cancel.is_valid()
    var continue_button := button(p, "Continue", Vector2(1390 if can_cancel else 820, 1480), Vector2(960, 235), close_overlay)
    if can_cancel:
        button(p, "Cancel Match" if session_role == "host" else "Leave Party", Vector2(250, 1480), Vector2(960, 235), party_review_cancel)
    continue_button.disabled = true
    reveal_token += 1
    reveal_entries(entries, continue_button, reveal_token)

func reveal_entries(entries: Array[Dictionary], continue_button: Button, token: int) -> void:
    for entry in entries:
        await get_tree().create_timer(0.18, true).timeout
        if token != reveal_token or current_view != "modifiers":
            return
        entry["label"].text = entry["text"]
    reveal_done = true
    continue_button.disabled = false

func ensure_bus(bus_name: String) -> void:
    if AudioServer.get_bus_index(bus_name) < 0:
        AudioServer.add_bus()
        AudioServer.set_bus_name(AudioServer.bus_count - 1, bus_name)

func set_volume(bus_name: String, value: float) -> void:
    var index := AudioServer.get_bus_index(bus_name)
    var safe := clampf(value, 0, 1)
    AudioServer.set_bus_volume_db(index, linear_to_db(maxf(safe, 0.00001)))
    AudioServer.set_bus_mute(index, safe <= 0.0)
    var err := UI_SETTINGS.save_value(settings_path, "audio", bus_name, safe)
    if err != OK:
        push_error("Unable to save audio settings: " + str(err))

func set_framerate(value: float) -> void:
    Engine.max_fps = roundi(value)
    if UI_SETTINGS.save_value(settings_path, "video", "max_fps", Engine.max_fps) != OK:
        push_error("Unable to save max framerate")

func set_hud_opacity(value: float) -> void:
    hud_opacity = value
    hud_opacity_changed.emit(hud_opacity)
    if UI_SETTINGS.save_value(settings_path, "ui", "hud_opacity", hud_opacity) != OK:
        push_error("Unable to save HUD opacity")

func restore_audio() -> void:
    var config := ConfigFile.new()
    if config.load(settings_path) != OK:
        return
    for bus_name in ["Music", "SFX"]:
        if config.has_section_key("audio", bus_name):
            var value := clampf(float(config.get_value("audio", bus_name)), 0, 1)
            var index := AudioServer.get_bus_index(bus_name)
            AudioServer.set_bus_volume_db(index, linear_to_db(maxf(value, 0.00001)))
            AudioServer.set_bus_mute(index, value <= 0.0)

func _unhandled_input(event: InputEvent) -> void:
    if event.is_action_pressed("ui_cancel"):
        if current_view.is_empty():
            open_menu()
        elif current_view == "audio" or current_view == "confirm":
            show_view("menu")
        else:
            close_overlay()
        get_viewport().set_input_as_handled()

func _exit_tree() -> void:
    if paused_by_menu and get_tree() != null:
        get_tree().paused = false

func set_control_size(value: float) -> void:
    control_size = clampf(value, UI_SETTINGS.MIN_CONTROL_SIZE, UI_SETTINGS.MAX_CONTROL_SIZE)
    control_size_changed.emit(control_size)
    if UI_SETTINGS.save_value(settings_path, "ui", "control_size", control_size) != OK:
        push_warning("Could not save control size.")
