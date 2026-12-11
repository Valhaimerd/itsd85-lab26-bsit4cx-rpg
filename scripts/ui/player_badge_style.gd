extends RefCounted

const SOURCE := "res://assets/ui/character_selection/refinement/Player %d Badge Source.png"
const REGIONS := [
    Rect2i(135, 172, 1902, 377), Rect2i(67, 145, 2038, 430),
    Rect2i(48, 123, 2079, 452), Rect2i(89, 122, 1994, 464),
]

static var styles: Array[StyleBoxTexture] = []

static func create(seat: int, text: String, font_size := 12) -> Panel:
    if styles.is_empty():
        for i in range(REGIONS.size()):
            var source := load(SOURCE % (i + 1)) as Texture2D
            var image := source.get_image().get_region(REGIONS[i])
            image.resize(180, 39, Image.INTERPOLATE_LANCZOS)
            var style := StyleBoxTexture.new()
            style.texture = ImageTexture.create_from_image(image)
            style.texture_margin_left = 11
            style.texture_margin_right = 11
            style.texture_margin_top = 8
            style.texture_margin_bottom = 8
            style.set_content_margin_all(0)
            styles.append(style)
    var badge := Panel.new()
    badge.name = "Badge%d" % seat
    badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
    badge.add_theme_stylebox_override("panel", styles[seat - 1])
    var caption := Label.new()
    caption.name = "Text"
    caption.text = text
    caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    caption.add_theme_font_size_override("font_size", font_size)
    caption.add_theme_color_override("font_color", Color("ffe1a4"))
    caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
    badge.add_child(caption)
    caption.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    return badge
