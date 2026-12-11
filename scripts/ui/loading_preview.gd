extends Control

const DIR := "res://assets/ui/loading/"
const BACKGROUNDS := ["Loading Background Forest Journey.png", "Loading Background Root Shelter.png", "Loading Background Ruined Sanctuary.png"]
const TIPS := [
    "Turn toward unexplored ground. Solid terrain blocks your view.",
    "Drop through one-way platforms to reach lower ground.",
    "A grounded Dash can interrupt a skill and give you room to reposition.",
]
const GOLD := Color("ffe1aa")
static var next_background := 0

@export_range(0, 2) var background_index := 0
var runtime_mode := false
var party_mode := false
var map_name := "Ancient Forest"
var character_name := "Warrior"
var scenario_name := "Dim"
var background: TextureRect
var panel: Panel
var status: Label
var tip: Label
var progress: ProgressBar
var party_status: Label

static func take_background_index() -> int:
    var index := next_background
    next_background = (index + 1) % BACKGROUNDS.size()
    return index

func _ready() -> void:
    var backdrop := ColorRect.new()
    backdrop.color = Color("17110e")
    backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(backdrop)
    backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

    background = TextureRect.new()
    background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
    background.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(background)
    background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

    panel = Panel.new()
    panel.size = Vector2(920, 254 if party_mode else 207)
    var image := (load(DIR + "Loading Panel Source.png") as Texture2D).get_image().get_region(Rect2i(38, 248, 2097, 224))
    image.resize(1048, 112, Image.INTERPOLATE_LANCZOS)
    var style := StyleBoxTexture.new()
    style.texture = ImageTexture.create_from_image(image)
    style.texture_margin_left = 50
    style.texture_margin_right = 50
    style.texture_margin_top = 40
    style.texture_margin_bottom = 40
    panel.add_theme_stylebox_override("panel", style)
    add_child(panel)

    var copy := VBoxContainer.new()
    copy.add_theme_constant_override("separation", 8)
    panel.add_child(copy)
    copy.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    copy.offset_left = 28
    copy.offset_right = -28
    copy.offset_top = 19
    copy.offset_bottom = -18
    var context := VBoxContainer.new()
    copy.add_child(context)
    _label(context, map_name, 29, GOLD)
    _label(context, "%s  ·  Scenario %s" % [character_name, scenario_name], 16, Color("d5b995"))

    status = _label(copy, "Loading map assets…" if runtime_mode else "Loading artwork preview", 21, GOLD)
    status.name = "LoadingStatus"
    progress = ProgressBar.new()
    progress.name = "ResourceProgress"
    progress.show_percentage = party_mode
    progress.max_value = 1.0
    progress.step = 0.0
    progress.indeterminate = true
    progress.custom_minimum_size.y = 8
    progress.add_theme_stylebox_override("background", _surface(Color("20130f"), Color("6c4630")))
    progress.add_theme_stylebox_override("fill", _surface(Color("c7934e"), Color("e5b870")))
    copy.add_child(progress)
    if party_mode:
        party_status = _label(copy, "Waiting for party…", 16, GOLD)
        party_status.custom_minimum_size.y = 40
    tip = _label(copy, TIPS[background_index], 17, Color("ead1ad"))
    tip.name = "LoadingTip"
    tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    tip.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
    tip.custom_minimum_size.y = 40
    _show_background()
    resized.connect(_layout)
    _layout()

func _label(parent: Control, value: String, font_size: int, color: Color) -> Label:
    var label := Label.new()
    label.text = value
    label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
    label.add_theme_font_size_override("font_size", font_size)
    label.add_theme_color_override("font_color", color)
    parent.add_child(label)
    return label

func _surface(face: Color, edge: Color) -> StyleBoxFlat:
    var skin := StyleBoxFlat.new()
    skin.bg_color = face
    skin.border_color = edge
    skin.set_border_width_all(1)
    skin.set_corner_radius_all(4)
    skin.corner_detail = 1
    skin.content_margin_top = 6
    skin.content_margin_bottom = 6
    return skin

func _layout() -> void:
    var safe := Rect2(Vector2.ZERO, size)
    if OS.has_feature("mobile"):
        var display_safe := DisplayServer.get_display_safe_area()
        var window_size := Vector2(DisplayServer.window_get_size())
        if display_safe.has_area() and window_size.x > 0.0 and window_size.y > 0.0:
            var ratio := get_viewport().get_visible_rect().size / window_size
            var bounds := Rect2(Vector2(display_safe.position - DisplayServer.window_get_position()) * ratio, Vector2(display_safe.size) * ratio)
            if safe.intersects(bounds):
                safe = safe.intersection(bounds)
    panel.size.x = minf(920.0, maxf(1.0, safe.size.x - 36.0))
    panel.position = Vector2(safe.get_center().x - panel.size.x * 0.5, safe.end.y - panel.size.y - 18.0)

func _show_background() -> void:
    background.texture = load(DIR + BACKGROUNDS[background_index])
    tip.text = TIPS[background_index]

func set_task(message: String) -> void:
    status.text = message
    progress.accessibility_name = message
    progress.indeterminate = true

func set_load_progress(fraction: float, start := 0.0, span := 1.0) -> void:
    progress.indeterminate = false
    progress.value = start + clampf(fraction, 0.0, 1.0) * span

func set_party(players: Array) -> void:
    if not is_instance_valid(party_status): return
    var lines := PackedStringArray()
    var columns := PackedStringArray()
    for member in players:
        columns.append("P%d %s · %s" % [int(member.seat) + 1, str(member.name).left(20), member.load])
        if columns.size() == 2:
            lines.append("     ".join(columns))
            columns.clear()
    if not columns.is_empty():
        lines.append("     ".join(columns))
    party_status.text = "\n".join(lines)

func _unhandled_input(event: InputEvent) -> void:
    if not runtime_mode and event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_LEFT, KEY_RIGHT]:
        background_index = posmod(background_index + (1 if event.keycode == KEY_RIGHT else -1), BACKGROUNDS.size())
        _show_background()
