extends Control

const BACKGROUND := preload("res://tests/animated_menu_preview_20261116/preview.tscn")
const BUTTON_PATH := "C:/Users/Valhaimerd/Desktop/resources/icons and layouts/UI Assets/Shared/Button/Leather Button Normal Source.png"
const CLOTH_PATH := "C:/Users/Valhaimerd/Desktop/resources/icons and layouts/UI Assets/Main Menu/Cloth/Menu Cloth Source.png"
const LOGO_PATH := "C:/Users/Valhaimerd/Desktop/resources/icons and layouts/UI Assets/Shared/Brand/Bebu RPG Logo Source.png"
const CAPTURE_DIR := "res://tests/main_menu_preview_20261116/"
const BUTTON_LABELS := ["Singleplayer", "Multiplayer", "Options", "Quit"]
var buttons: Array[Button] = []
var title: TextureRect
var compact_branding := false
var status: Label
var cloth: TextureRect
var smoke_test := false

func button_style() -> StyleBoxTexture:
    var image := Image.load_from_file(BUTTON_PATH)
    assert(image != null and not image.is_empty(), "Missing approved button source")
    var atlas := AtlasTexture.new()
    atlas.atlas = ImageTexture.create_from_image(image)
    atlas.region = Rect2(133, 142, 1907, 436)
    var style := StyleBoxTexture.new()
    style.texture = atlas
    style.texture_margin_left = 95
    style.texture_margin_right = 95
    style.texture_margin_top = 80
    style.texture_margin_bottom = 80
    return style

func _ready() -> void:
    smoke_test = OS.get_cmdline_user_args().has("--menu-smoke")
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    add_child(BACKGROUND.instantiate())
    var layer := CanvasLayer.new()
    add_child(layer)
    var ui := Control.new()
    ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
    layer.add_child(ui)

    var cloth_image := Image.load_from_file(CLOTH_PATH)
    assert(cloth_image != null and not cloth_image.is_empty(), "Missing approved menu cloth")
    cloth = TextureRect.new()
    cloth.name = "MenuCloth"
    cloth.texture = ImageTexture.create_from_image(cloth_image)
    cloth.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    cloth.stretch_mode = TextureRect.STRETCH_SCALE
    cloth.mouse_filter = Control.MOUSE_FILTER_IGNORE
    ui.add_child(cloth)

    var font := SystemFont.new()
    font.font_names = PackedStringArray(["Georgia", "Times New Roman", "serif"])
    var logo_image := Image.load_from_file(LOGO_PATH)
    assert(logo_image != null and not logo_image.is_empty(), "Missing approved logo source")
    var logo_atlas := AtlasTexture.new()
    logo_atlas.atlas = ImageTexture.create_from_image(logo_image)
    logo_atlas.region = Rect2(238, 75, 1297, 755)
    title = TextureRect.new()
    title.name = "BebuRPGLogo"
    title.texture = logo_atlas
    title.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    title.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    title.mouse_filter = Control.MOUSE_FILTER_IGNORE
    ui.add_child(title)
    var normal := button_style()
    var pressed: StyleBoxTexture = normal.duplicate()
    pressed.modulate_color = Color(0.72, 0.72, 0.72, 1.0)
    var disabled: StyleBoxTexture = normal.duplicate()
    disabled.modulate_color = Color(0.48, 0.48, 0.48, 0.85)
    var focus := StyleBoxFlat.new()
    focus.bg_color = Color(0, 0, 0, 0)
    focus.border_color = Color(1.0, 0.85, 0.54, 1.0)
    focus.set_border_width_all(7)
    for name_text in BUTTON_LABELS:
        var button := Button.new()
        button.name = name_text
        button.text = name_text
        button.size = Vector2(1400, 280)
        button.add_theme_font_override("font", font)
        button.add_theme_font_size_override("font_size", 125)
        button.add_theme_color_override("font_color", Color(1.0, 0.88, 0.68))
        button.add_theme_color_override("font_pressed_color", Color(1.0, 0.93, 0.78))
        button.add_theme_color_override("font_disabled_color", Color(0.66, 0.61, 0.55))
        button.add_theme_stylebox_override("normal", normal)
        button.add_theme_stylebox_override("hover", normal)
        button.add_theme_stylebox_override("pressed", pressed)
        button.add_theme_stylebox_override("disabled", disabled)
        button.add_theme_stylebox_override("focus", focus)
        button.pressed.connect(_on_action.bind(name_text))
        ui.add_child(button)
        buttons.append(button)
    status = Label.new()
    status.name = "PreviewStatus"
    status.text = ""
    status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    status.add_theme_font_override("font", font)
    status.add_theme_color_override("font_color", Color(1.0, 0.88, 0.68, 0.9))
    status.mouse_filter = Control.MOUSE_FILTER_IGNORE
    ui.add_child(status)

    var vignette := ColorRect.new()
    vignette.name = "Vignette"
    vignette.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var shader := Shader.new()
    shader.code = "shader_type canvas_item; void fragment() { float e = max(abs(UV.x - 0.5) * 2.0, abs(UV.y - 0.5) * 2.0); COLOR = vec4(0.0, 0.0, 0.0, smoothstep(0.55, 1.15, e) * 0.42); }"
    var material := ShaderMaterial.new()
    material.shader = shader
    vignette.material = material
    ui.add_child(vignette)
    get_viewport().size_changed.connect(_layout)
    _layout()
    if smoke_test:
        _run_smoke.call_deferred()

func _layout() -> void:
    if title == null:
        return
    var viewport_size := get_viewport_rect().size
    var scene_size := Vector2(1672.0, 941.0)
    var scene_scale := minf(viewport_size.x / scene_size.x, viewport_size.y / scene_size.y)
    var view := scene_size * scene_scale
    var origin := (viewport_size - view) * 0.5
    var factor := view.x / 1280.0
    var center_x := origin.x + view.x * 0.76
    cloth.position = origin + Vector2(view.x * 0.51, view.y * -0.045)
    cloth.size = Vector2(view.x * 0.49, view.y * 1.05)
    var logo_size := Vector2(view.x * (0.20 if compact_branding else 0.29), view.y * (0.16 if compact_branding else 0.245))
    title.position = origin + Vector2(view.x * 0.76 - logo_size.x * 0.5, view.y * (0.025 if compact_branding else 0.035))
    title.size = logo_size
    var scale_value := 0.22 * factor
    for i in range(buttons.size()):
        buttons[i].scale = Vector2.ONE * scale_value
        buttons[i].position = Vector2(center_x - 700.0 * scale_value, origin.y + view.y * 0.30 + i * view.y * 0.12)
    status.position = origin + Vector2(view.x * 0.53, view.y * 0.81)
    status.size = Vector2(view.x * 0.46, 28.0 * factor)
    status.add_theme_font_size_override("font_size", maxi(12, int(16.0 * factor)))

func _on_action(action: String) -> void:
    if action == "Quit" and not smoke_test:
        get_tree().quit()
    else:
        status.text = action + ": preview only" if action != "Quit" else "Quit: preview only"

func _run_smoke() -> void:
    await get_tree().process_frame
    for i in range(buttons.size()):
        var point := buttons[i].get_global_rect().get_center()
        var motion := InputEventMouseMotion.new()
        motion.position = point
        get_viewport().push_input(motion, true)
        var click := InputEventMouseButton.new()
        click.button_index = MOUSE_BUTTON_LEFT
        click.position = point
        click.pressed = true
        get_viewport().push_input(click, true)
        click = InputEventMouseButton.new()
        click.button_index = MOUSE_BUTTON_LEFT
        click.position = point
        click.pressed = false
        get_viewport().push_input(click, true)
        await get_tree().process_frame
        if not status.text.begins_with(BUTTON_LABELS[i] + ":"):
            push_error("Button input did not reach " + BUTTON_LABELS[i])
            get_tree().quit(1)
            return
    print("MENU_INPUT_CHECK four pointer clicks passed")
    status.text = ""
    for window_size in [Vector2i(1280, 720), Vector2i(960, 540), Vector2i(1024, 768)]:
        DisplayServer.window_set_size(window_size)
        await get_tree().create_timer(0.4).timeout
        _layout()
        await RenderingServer.frame_post_draw
        var image := get_viewport().get_texture().get_image()
        var path := CAPTURE_DIR + "preview_%dx%d.png" % [window_size.x, window_size.y]
        var error := image.save_png(path)
        print("MENU_CAPTURE ", path, " result=", error, " viewport=", get_viewport_rect().size)
        if error != OK:
            get_tree().quit(1)
            return
    get_tree().quit()
