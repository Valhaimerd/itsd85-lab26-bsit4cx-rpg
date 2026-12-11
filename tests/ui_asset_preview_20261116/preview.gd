extends Control

const BUTTON_PATH := "C:/Users/Valhaimerd/Desktop/resources/icons and layouts/UI Assets/Shared/Button/Leather Button Normal Source.png"
const PANEL_PATH := "C:/Users/Valhaimerd/Desktop/resources/icons and layouts/UI Assets/Shared/Panel/Leather Panel Source.png"
var status: Label
var presses := 0

func make_style(path: String, region: Rect2, margin_x: float, margin_y: float) -> StyleBoxTexture:
    var image := Image.load_from_file(path)
    assert(image != null and not image.is_empty(), "Missing preview image: " + path)
    var source := ImageTexture.create_from_image(image)
    var atlas := AtlasTexture.new()
    atlas.atlas = source
    atlas.region = region
    var style := StyleBoxTexture.new()
    style.texture = atlas
    style.texture_margin_left = margin_x
    style.texture_margin_right = margin_x
    style.texture_margin_top = margin_y
    style.texture_margin_bottom = margin_y
    return style

func add_button(parent: Control, pos: Vector2, size: Vector2, label: String, normal: StyleBoxTexture) -> void:
    var button := Button.new()
    button.name = label.replace(" ", "")
    button.position = pos
    button.size = size
    button.text = label
    button.add_theme_stylebox_override("normal", normal)
    var pressed: StyleBoxTexture = normal.duplicate()
    pressed.modulate_color = Color(0.72, 0.72, 0.72, 1.0)
    button.add_theme_stylebox_override("pressed", pressed)
    button.add_theme_stylebox_override("hover", normal)
    button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
    button.add_theme_color_override("font_color", Color(1.0, 0.89, 0.70))
    button.add_theme_font_size_override("font_size", 120)
    button.pressed.connect(func():
        presses += 1
        status.text = "Pressed " + str(presses) + " time(s)"
    )
    parent.add_child(button)

func _ready() -> void:
    texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    var bg := ColorRect.new()
    bg.name = "Background"
    bg.color = Color(0.055, 0.065, 0.08)
    bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(bg)
    var heading := Label.new()
    heading.text = "UI SOURCE PREVIEW — 1280 × 720"
    heading.position = Vector2(56, 32)
    heading.add_theme_font_size_override("font_size", 24)
    add_child(heading)
    var panel_style := make_style(PANEL_PATH, Rect2(59, 90, 1656, 706), 100, 85)
    var button_style := make_style(BUTTON_PATH, Rect2(133, 142, 1907, 436), 95, 80)
    var panel := Panel.new()
    panel.name = "LeatherPanel"
    panel.position = Vector2(120, 120)
    panel.size = Vector2(2500, 1450)
    panel.scale = Vector2(0.25, 0.25)
    panel.add_theme_stylebox_override("panel", panel_style)
    add_child(panel)
    var title := Label.new()
    title.text = "LEATHER COMPONENT TEST"
    title.position = Vector2(230, 155)
    title.add_theme_font_size_override("font_size", 120)
    title.add_theme_color_override("font_color", Color(1.0, 0.89, 0.70))
    panel.add_child(title)
    add_button(panel, Vector2(360, 500), Vector2(1800, 400), "Singleplayer", button_style)
    add_button(panel, Vector2(560, 1020), Vector2(1400, 340), "Options", button_style)
    status = Label.new()
    status.name = "PressStatus"
    status.text = "Press a button"
    status.position = Vector2(780, 220)
    status.add_theme_font_size_override("font_size", 25)
    add_child(status)
    var note := Label.new()
    note.text = "Test only: atlas margins and pressed tint are provisional."
    note.position = Vector2(120, 550)
    note.add_theme_font_size_override("font_size", 18)
    add_child(note)
