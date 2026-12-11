extends Node

# Isolated review scene: external workspace images and preview-only settings/buses.
const MAIN_MENU := preload("res://tests/main_menu_preview_20261116/preview.tscn")
const ROOT := "C:/Users/Valhaimerd/Desktop/resources/icons and layouts/"
const ASSETS := ROOT + "UI Assets/"
const GAME_BACKDROP := ROOT + "Planned Layouts/In Game Layout Revisioned V2.png"
const CAPTURE_DIR := "res://tests/ui_flow_preview_20261116/"
const BACKGROUNDS := ["Loading Background Forest Journey.png", "Loading Background Root Shelter.png", "Loading Background Ruined Sanctuary.png"]
const CANVAS := Vector2(1280, 720)
const S := 0.25
const GOLD := Color("ffe1aa")
const BUS_MUSIC := "UIFlowPreviewMusic"
const BUS_SOUND := "UIFlowPreviewSound"

var canvas: Control
var overlay: CanvasLayer
var background_node: Node
var current_view := ""
var settings_path := "user://ui_flow_preview_settings.cfg"
var settings := {"music": 0.8, "sound": 0.8, "player_name": "Player"}
var image_cache := {}
var music_slider: HSlider
var sound_slider: HSlider
var name_field: LineEdit
var search_field: LineEdit
var error_label: Label
var status_label: Label
var loading_panel: Panel
var apply_button: Button
var pause_options_button: Button
var quit_button: Button
var cancel_button: Button
var confirm_button: Button
var last_action := ""
var loading_ready := false
var loading_failed := false
var loading_requested := false
var loading_started := false
var background_index := 0
var smoking := false
var font := SystemFont.new()

func texture(path: String, area := Rect2i()) -> Texture2D:
    var key := path + str(area)
    if image_cache.has(key):
        return image_cache[key]
    var img := Image.load_from_file(path)
    assert(img != null and not img.is_empty(), "Missing approved image: " + path)
    if area.size != Vector2i.ZERO:
        img = img.get_region(area)
    var tex := ImageTexture.create_from_image(img)
    image_cache[key] = tex
    return tex

func small_icon(path: String, area: Rect2i, size: Vector2i) -> Texture2D:
    var key := path + str(area) + str(size)
    if image_cache.has(key):
        return image_cache[key]
    var img := Image.load_from_file(path)
    assert(img != null and not img.is_empty(), "Missing approved icon: " + path)
    img = img.get_region(area)
    img.resize(size.x, size.y, Image.INTERPOLATE_NEAREST)
    var tex := ImageTexture.create_from_image(img)
    image_cache[key] = tex
    return tex

func style(path: String, area: Rect2i, mx: float, my: float) -> StyleBoxTexture:
    var result := StyleBoxTexture.new()
    result.texture = texture(path, area)
    result.texture_margin_left = mx
    result.texture_margin_right = mx
    result.texture_margin_top = my
    result.texture_margin_bottom = my
    return result

func panel_style() -> StyleBoxTexture:
    return style(ASSETS + "Shared/Panel/Leather Panel Source.png", Rect2i(59, 90, 1656, 706), 100, 85)

func button_style() -> StyleBoxTexture:
    return style(ASSETS + "Shared/Button/Leather Button Normal Source.png", Rect2i(133, 142, 1907, 436), 95, 80)

func focus_style() -> StyleBoxFlat:
    var focus := StyleBoxFlat.new()
    focus.bg_color = Color(0, 0, 0, 0)
    focus.border_color = Color("ffdb80")
    focus.set_border_width_all(7)
    focus.set_expand_margin_all(5)
    return focus

func make_panel(at: Vector2, physical_size: Vector2, skin: StyleBox) -> Panel:
    var p := Panel.new()
    p.position = at
    p.size = physical_size / S
    p.scale = Vector2.ONE * S
    p.add_theme_stylebox_override("panel", skin)
    canvas.add_child(p)
    return p

func label(parent: Control, value: String, at: Vector2, dimensions: Vector2, size: int, centered := false) -> Label:
    var l := Label.new()
    l.text = value
    l.position = at
    l.size = dimensions
    l.add_theme_font_override("font", font)
    l.add_theme_color_override("font_color", GOLD)
    l.add_theme_font_size_override("font_size", size)
    l.mouse_filter = Control.MOUSE_FILTER_IGNORE
    if centered:
        l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    parent.add_child(l)
    return l

func button(parent: Control, caption: String, at: Vector2, dimensions: Vector2, callback: Callable) -> Button:
    var b := Button.new()
    b.text = caption
    b.position = at
    b.size = dimensions
    b.focus_mode = Control.FOCUS_ALL
    b.add_theme_font_override("font", font)
    b.add_theme_font_size_override("font_size", 104)
    b.add_theme_color_override("font_color", GOLD)
    var normal := button_style()
    b.add_theme_stylebox_override("normal", normal)
    b.add_theme_stylebox_override("hover", normal)
    var pressed := normal.duplicate() as StyleBoxTexture
    pressed.modulate_color = Color(0.72, 0.72, 0.72, 1)
    b.add_theme_stylebox_override("pressed", pressed)
    b.add_theme_stylebox_override("focus", focus_style())
    b.pressed.connect(callback)
    parent.add_child(b)
    return b

func icon_button(parent: Control, at: Vector2, callback: Callable) -> Button:
    var b := Button.new()
    b.position = at
    b.size = Vector2(160, 160)
    b.tooltip_text = "Close"
    b.icon = small_icon(ASSETS + "Shared/Icons/Close Icon Source.png", Rect2i(470, 238, 597, 590), Vector2i(112, 112))
    b.expand_icon = true
    for n in ["normal", "hover", "pressed"]:
        b.add_theme_stylebox_override(n, StyleBoxEmpty.new())
    b.add_theme_stylebox_override("focus", focus_style())
    b.button_down.connect(func(): b.modulate = Color(0.72, 0.72, 0.72, 1))
    b.button_up.connect(func(): b.modulate = Color.WHITE)
    b.pressed.connect(callback)
    parent.add_child(b)
    return b

func set_background(kind: String) -> void:
    if background_node != null:
        remove_child(background_node)
        background_node.queue_free()
        background_node = null
    if kind == "options" or kind == "search" or kind == "menu":
        background_node = MAIN_MENU.instantiate()
        add_child(background_node)
        background_node.buttons[2].pressed.connect(func():
            if current_view == "menu":
                show_view("options")
        )
    else:
        var layer := CanvasLayer.new()
        layer.layer = -10
        var picture := TextureRect.new()
        var path := GAME_BACKDROP
        if kind == "loading":
            path = ASSETS + "Loading Backgrounds/" + BACKGROUNDS[background_index]
        picture.texture = texture(path)
        picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
        picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
        picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
        layer.add_child(picture)
        add_child(layer)
        background_node = layer

func resize_canvas() -> void:
    var v := get_viewport().get_visible_rect().size
    var factor := minf(v.x / CANVAS.x, v.y / CANVAS.y)
    canvas.scale = Vector2.ONE * factor
    canvas.position = (v - CANVAS * factor) * 0.5
    if loading_panel != null:
        loading_panel.position.y = 562.0 + canvas.position.y / factor

func clear_canvas() -> void:
    for c in canvas.get_children():
        canvas.remove_child(c)
        c.queue_free()
    music_slider = null
    sound_slider = null
    name_field = null
    search_field = null
    error_label = null
    status_label = null
    loading_panel = null
    apply_button = null
    pause_options_button = null
    quit_button = null
    cancel_button = null
    confirm_button = null

func dim() -> void:
    var shade := ColorRect.new()
    shade.position = Vector2.ZERO
    shade.size = CANVAS
    shade.color = Color(0, 0, 0, 0.55)
    shade.mouse_filter = Control.MOUSE_FILTER_STOP
    canvas.add_child(shade)

func make_field(parent: Control, at: Vector2, dimensions: Vector2, initial: String, placeholder: String) -> LineEdit:
    var edit := LineEdit.new()
    edit.position = at
    edit.size = dimensions
    edit.text = initial
    edit.placeholder_text = placeholder
    edit.add_theme_font_override("font", font)
    edit.add_theme_font_size_override("font_size", 86)
    edit.add_theme_color_override("font_color", GOLD)
    edit.add_theme_color_override("font_placeholder_color", Color("b6a38b"))
    var field_skin := style(ASSETS + "Shared/Text Field/Text Field Source.png", Rect2i(95, 191, 1982, 341), 110, 90)
    field_skin.content_margin_left = 80
    field_skin.content_margin_right = 80
    edit.add_theme_stylebox_override("normal", field_skin)
    edit.add_theme_stylebox_override("focus", focus_style())
    parent.add_child(edit)
    return edit

func make_slider(parent: Control, kind: String, at: Vector2) -> HSlider:
    var group := Control.new()
    group.position = at
    group.size = Vector2(1100, 180)
    parent.add_child(group)
    var track := Panel.new()
    track.position = Vector2(0, 45)
    track.size = Vector2(1000, 95)
    track.mouse_filter = Control.MOUSE_FILTER_IGNORE
    track.add_theme_stylebox_override("panel", style(ASSETS + "Shared/Slider/Slider Track Source.png", Rect2i(64, 274, 2044, 175), 90, 55))
    group.add_child(track)
    var fill := ColorRect.new()
    fill.position = Vector2(35, 82)
    fill.size = Vector2(930 * float(settings[kind]), 22)
    fill.color = Color("e5a34e")
    fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
    group.add_child(fill)
    var slider := HSlider.new()
    slider.position = Vector2.ZERO
    slider.size = Vector2(1000, 180)
    slider.min_value = 0.0
    slider.max_value = 1.0
    slider.step = 0.01
    slider.value = float(settings[kind])
    slider.add_theme_stylebox_override("slider", StyleBoxEmpty.new())
    slider.add_theme_stylebox_override("grabber_area", StyleBoxEmpty.new())
    slider.add_theme_stylebox_override("grabber_area_highlight", StyleBoxEmpty.new())
    slider.add_theme_stylebox_override("focus", focus_style())
    var knob := small_icon(ASSETS + "Shared/Slider/Slider Handle Source.png", Rect2i(320, 238, 672, 721), Vector2i(145, 155))
    slider.add_theme_icon_override("grabber", knob)
    slider.add_theme_icon_override("grabber_highlight", knob)
    slider.add_theme_icon_override("grabber_disabled", knob)
    group.add_child(slider)
    var value := label(group, "%d%%" % roundi(slider.value * 100), Vector2(1010, 38), Vector2(260, 130), 75)
    slider.value_changed.connect(func(v: float):
        fill.size.x = 930 * v
        value.text = "%d%%" % roundi(v * 100)
        settings[kind] = v
        update_bus(kind, v)
        save_settings()
    )
    return slider

func add_edit_icon(parent: Control, at: Vector2) -> void:
    var icon := TextureRect.new()
    icon.position = at
    icon.size = Vector2(120, 120)
    icon.texture = small_icon(ASSETS + "Shared/Icons/Edit Icon Source.png", Rect2i(519, 199, 572, 629), Vector2i(104, 112))
    icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
    parent.add_child(icon)

func options(game: bool) -> void:
    dim()
    var p := make_panel(Vector2(345, 128), Vector2(590, 464), panel_style())
    label(p, "Options", Vector2(0, 115), Vector2(2360, 150), 125, true)
    icon_button(p, Vector2(2110, 115), func(): show_view("pause" if game else "menu"))
    label(p, "Music", Vector2(230, 490), Vector2(680, 140), 102)
    music_slider = make_slider(p, "music", Vector2(950, 470))
    label(p, "Sound", Vector2(230, 790), Vector2(680, 140), 102)
    sound_slider = make_slider(p, "sound", Vector2(950, 770))
    if not game:
        add_edit_icon(p, Vector2(205, 1135))
        var name_label := label(p, "Name", Vector2(355, 1105), Vector2(450, 180), 92)
        name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
        name_field = make_field(p, Vector2(850, 1060), Vector2(1260, 180), str(settings["player_name"]), "Name")
        name_field.alignment = HORIZONTAL_ALIGNMENT_CENTER
        error_label = label(p, "", Vector2(850, 1255), Vector2(1260, 100), 60)
        apply_button = button(p, "Apply", Vector2(750, 1480), Vector2(850, 240), apply_name)
    else:
        button(p, "Back", Vector2(750, 1400), Vector2(850, 240), func(): show_view("pause"))

func apply_name() -> void:
    var candidate := name_field.text.strip_edges()
    if candidate.is_empty():
        error_label.text = "Name cannot be empty"
        name_field.grab_focus()
        return
    settings["player_name"] = candidate
    save_settings()
    last_action = "name_applied"
    show_view("menu")

func pause_menu() -> void:
    dim()
    var p := make_panel(Vector2(438, 137), Vector2(404, 446), panel_style())
    label(p, "Menu", Vector2(0, 130), Vector2(1616, 160), 128, true)
    button(p, "Resume", Vector2(180, 420), Vector2(1256, 255), func(): last_action = "resume_preview"; show_view("game"))
    pause_options_button = button(p, "Options", Vector2(180, 775), Vector2(1256, 255), func(): show_view("game_options"))
    quit_button = button(p, "Quit Stage", Vector2(180, 1130), Vector2(1256, 255), func(): show_view("confirm"))

func confirmation() -> void:
    dim()
    var p := make_panel(Vector2(350, 210), Vector2(580, 300), panel_style())
    label(p, "Quit Stage?", Vector2(0, 125), Vector2(2320, 150), 125, true)
    label(p, "The current attempt will be lost.", Vector2(140, 390), Vector2(2040, 130), 90, true)
    cancel_button = button(p, "Cancel", Vector2(200, 795), Vector2(850, 250), func(): show_view("pause"))
    confirm_button = button(p, "Quit Stage", Vector2(1260, 795), Vector2(850, 250), func(): last_action = "quit_confirmed_preview"; show_view("pause"))

func search_example() -> void:
    dim()
    var p := make_panel(Vector2(345, 190), Vector2(590, 340), panel_style())
    label(p, "Manual Search", Vector2(0, 150), Vector2(2360, 140), 118, true)
    search_field = make_field(p, Vector2(250, 520), Vector2(1860, 200), "", "Enter lobby name")
    button(p, "Back", Vector2(750, 990), Vector2(850, 240), func(): show_view("menu"))

func loading() -> void:
    var skin := style(ASSETS + "Shared/Panel/Loading Panel Source.png", Rect2i(38, 248, 2097, 224), 100, 80)
    var p := make_panel(Vector2(18, 562), Vector2(1244, 136), skin)
    loading_panel = p
    status_label = label(p, "Loading preview resource...", Vector2(170, 95), Vector2(4300, 160), 118)
    label(p, "TIP: Watch your surroundings.", Vector2(170, 290), Vector2(4300, 120), 88)
    if not loading_started:
        loading_started = true
        var err := ResourceLoader.load_threaded_request("res://icon.svg")
        loading_requested = err == OK
        loading_failed = err != OK
    update_loading_text()

func update_loading_text() -> void:
    if status_label == null:
        return
    if loading_failed:
        status_label.text = "Preview resource failed to load"
    elif loading_ready:
        status_label.text = "Preview resource ready"
    else:
        status_label.text = "Loading preview resource..."

func show_view(view: String) -> void:
    current_view = view
    clear_canvas()
    set_background(view)
    match view:
        "options": options(false)
        "pause": pause_menu()
        "game_options": options(true)
        "confirm": confirmation()
        "search": search_example()
        "loading": loading()
    resize_canvas()

func create_bus(bus_name: String) -> void:
    if AudioServer.get_bus_index(bus_name) < 0:
        AudioServer.add_bus()
        AudioServer.set_bus_name(AudioServer.bus_count - 1, bus_name)

func update_bus(kind: String, value: float) -> void:
    var index := AudioServer.get_bus_index(BUS_MUSIC if kind == "music" else BUS_SOUND)
    AudioServer.set_bus_volume_db(index, linear_to_db(maxf(value, 0.00001)))
    AudioServer.set_bus_mute(index, value <= 0.0)

func save_settings() -> void:
    var config := ConfigFile.new()
    for key in settings:
        config.set_value("preview", key, settings[key])
    var err := config.save(settings_path)
    if err != OK:
        push_error("Cannot save preview settings: " + str(err))

func load_settings() -> void:
    var config := ConfigFile.new()
    if config.load(settings_path) == OK:
        for key in settings:
            settings[key] = config.get_value("preview", key, settings[key])

func _ready() -> void:
    smoking = OS.get_cmdline_user_args().has("--smoke")
    if smoking:
        settings_path = "user://ui_flow_smoke_%d.cfg" % Time.get_ticks_usec()
    font.font_names = PackedStringArray(["Georgia", "Times New Roman", "serif"])
    create_bus(BUS_MUSIC)
    create_bus(BUS_SOUND)
    load_settings()
    update_bus("music", float(settings["music"]))
    update_bus("sound", float(settings["sound"]))
    overlay = CanvasLayer.new()
    overlay.layer = 100
    add_child(overlay)
    canvas = Control.new()
    canvas.size = CANVAS
    canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
    canvas.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    overlay.add_child(canvas)
    get_viewport().size_changed.connect(resize_canvas)
    show_view("options")
    if smoking:
        smoke.call_deferred()

func _process(_delta: float) -> void:
    if loading_requested and not loading_ready and not loading_failed:
        var status := ResourceLoader.load_threaded_get_status("res://icon.svg")
        if status == ResourceLoader.THREAD_LOAD_LOADED:
            var resource := ResourceLoader.load_threaded_get("res://icon.svg")
            loading_ready = resource != null
            loading_failed = resource == null
            update_loading_text()
        elif status == ResourceLoader.THREAD_LOAD_FAILED or status == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
            loading_failed = true
            update_loading_text()

func _input(event: InputEvent) -> void:
    if smoking or not event is InputEventKey or not event.pressed or event.echo:
        return
    if get_viewport().gui_get_focus_owner() is LineEdit:
        return
    match event.keycode:
        KEY_1: show_view("options")
        KEY_2: show_view("pause")
        KEY_3: show_view("loading")
        KEY_4: show_view("search")
        KEY_RIGHT:
            if current_view == "loading":
                background_index = (background_index + 1) % BACKGROUNDS.size()
                show_view("loading")

func capture(name_value: String) -> bool:
    await RenderingServer.frame_post_draw
    var err := get_viewport().get_texture().get_image().save_png(CAPTURE_DIR + name_value + ".png")
    print("UI_CAPTURE ", name_value, " result=", err)
    return err == OK

func fail(reason: String) -> void:
    push_error("UI_FLOW_CHECK failed: " + reason)
    if FileAccess.file_exists(settings_path):
        DirAccess.remove_absolute(ProjectSettings.globalize_path(settings_path))
    get_tree().quit(1)

func pointer_click(control: Control, horizontal_fraction := 0.5) -> void:
    var rect := control.get_global_rect()
    var point := rect.position + Vector2(rect.size.x * horizontal_fraction, rect.size.y * 0.5)
    var motion := InputEventMouseMotion.new()
    motion.position = point
    get_viewport().push_input(motion, true)
    var event := InputEventMouseButton.new()
    event.button_index = MOUSE_BUTTON_LEFT
    event.position = point
    event.pressed = true
    get_viewport().push_input(event, true)
    event = InputEventMouseButton.new()
    event.button_index = MOUSE_BUTTON_LEFT
    event.position = point
    event.pressed = false
    get_viewport().push_input(event, true)

func smoke() -> void:
    await get_tree().process_frame
    music_slider.value = 0.0
    if not AudioServer.is_bus_mute(AudioServer.get_bus_index(BUS_MUSIC)):
        fail("music zero did not mute"); return
    music_slider.value = 0.45
    sound_slider.value = 0.35
    if AudioServer.is_bus_mute(AudioServer.get_bus_index(BUS_MUSIC)):
        fail("music did not unmute"); return
    if not is_equal_approx(AudioServer.get_bus_volume_linear(AudioServer.get_bus_index(BUS_SOUND)), 0.35):
        fail("sound bus did not update"); return
    pointer_click(music_slider, 0.8)
    await get_tree().process_frame
    if music_slider.value <= 0.45:
        fail("slider did not respond to pointer input"); return
    music_slider.value = 0.45
    sound_slider.grab_focus()
    await get_tree().process_frame
    var right := InputEventAction.new()
    right.action = "ui_right"
    right.pressed = true
    get_viewport().push_input(right, true)
    await get_tree().process_frame
    if sound_slider.value <= 0.35:
        fail("slider did not respond to keyboard input"); return
    right = InputEventAction.new()
    right.action = "ui_right"
    right.pressed = false
    get_viewport().push_input(right, true)
    sound_slider.value = 0.35
    name_field.grab_focus()
    await get_tree().process_frame
    var digit := InputEventKey.new()
    digit.keycode = KEY_1
    digit.pressed = true
    smoking = false
    _input(digit)
    smoking = true
    if current_view != "options":
        fail("text field digit triggered a preview shortcut"); return
    name_field.release_focus()
    if not await capture("options_1280x720"):
        fail("options capture"); return
    name_field.text = "   "
    pointer_click(apply_button)
    await get_tree().process_frame
    if current_view != "options" or error_label.text.is_empty():
        fail("empty name accepted"); return
    name_field.text = "Bebu"
    pointer_click(apply_button)
    await get_tree().process_frame
    settings["player_name"] = "Changed in memory"
    load_settings()
    if settings["player_name"] != "Bebu" or not is_equal_approx(float(settings["music"]), 0.45):
        fail("preview settings did not persist"); return
    pointer_click(background_node.buttons[2])
    await get_tree().process_frame
    if current_view != "options" or name_field.text != "Bebu":
        fail("menu Options button or restored name"); return
    show_view("pause")
    await get_tree().process_frame
    if not await capture("ingame_menu_1280x720"):
        fail("menu capture"); return
    pointer_click(pause_options_button)
    await get_tree().process_frame
    if name_field != null or not is_equal_approx(music_slider.value, 0.45):
        fail("in-game audio settings or name restriction"); return
    if not await capture("ingame_options_1280x720"):
        fail("in-game options capture"); return
    show_view("pause")
    pointer_click(quit_button)
    await get_tree().process_frame
    if current_view != "confirm":
        fail("quit button did not open confirmation"); return
    if not await capture("quit_confirm_1280x720"):
        fail("confirmation capture"); return
    pointer_click(cancel_button)
    await get_tree().process_frame
    if current_view != "pause":
        fail("cancel confirmation"); return
    pointer_click(quit_button)
    await get_tree().process_frame
    pointer_click(confirm_button)
    await get_tree().process_frame
    if current_view != "pause" or last_action != "quit_confirmed_preview":
        fail("confirm preview action"); return
    show_view("search")
    search_field.text = "Forest lobby"
    if search_field.text != "Forest lobby":
        fail("search field"); return
    await get_tree().process_frame
    if not await capture("search_1280x720"):
        fail("search capture"); return
    for i in range(BACKGROUNDS.size()):
        background_index = i
        show_view("loading")
        await get_tree().process_frame
        if not await capture("loading_%d_1280x720" % (i + 1)):
            fail("loading capture"); return
    for frame in range(120):
        if loading_ready or loading_failed:
            break
        await get_tree().process_frame
    if not loading_ready or loading_failed:
        fail("actual background resource did not load"); return
    for size in [Vector2i(960, 540), Vector2i(1024, 768)]:
        DisplayServer.window_set_size(size)
        await get_tree().create_timer(0.4).timeout
        show_view("options")
        await get_tree().process_frame
        if not await capture("options_%dx%d" % [size.x, size.y]):
            fail("resized options capture"); return
        for i in range(BACKGROUNDS.size()):
            background_index = i
            show_view("loading")
            await get_tree().process_frame
            if not await capture("loading_%d_%dx%d" % [i + 1, size.x, size.y]):
                fail("resized loading capture"); return
    print("UI_FLOW_CHECK audio_pointer_and_keyboard=pass muted_zero=pass settings=pass text_focus=pass name_validation=pass menu_open=pass in_game_no_name=pass confirmation_cancel_and_confirm=pass search=pass backgrounds=3 real_resource=ready")
    if FileAccess.file_exists(settings_path):
        DirAccess.remove_absolute(ProjectSettings.globalize_path(settings_path))
    get_tree().quit(0)
