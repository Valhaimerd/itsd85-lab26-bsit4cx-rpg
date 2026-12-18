extends Control

const HUD_PATH := "res://assets/ui/hud/"
const ICON_PATH := "res://assets/ui/phase2/Warrior/"
const ROW_SIZE := Vector2(220, 85)
const SLOT_SIZE := 49.0 * 1.4
const SLOT_STEP := SLOT_SIZE + 4.0
const DETAIL_SIZE := Vector2(350, 150)
const DETAIL_PADDING := 14.0
const DETAIL_GAP := 8.0
const DETAIL_SLOT_GAP := 6.0
const DETAIL_ICON_SIZE := 46.0
const DETAIL_TIMER_WIDTH := 64.0
const BAR_WIDTH := 123.0
const BADGES := preload("res://scripts/ui/player_badge_style.gd")
const PORTRAIT := preload("res://scripts/ui/character_portrait.gd")
const NAME_X := 84.0
const SEAT_BADGE_WIDTH := 27.0
const SEAT_BADGE_GAP := 4.0
@export var row_width_factor := 1.0

var party_rows: Array[Dictionary] = []
var status_slots: Array[Dictionary] = []
var status_group: Control
var detail_panel: Panel
var detail_icon: TextureRect
var detail_title: Label
var detail_body: Label
var detail_time: Label
var encounter_panel: Control
var held_pointer := -999
var held_effect := ""
var party_background: Texture2D
var safe_bounds := Rect2()
var status_columns := 2
var shown_statuses := 0

func _ready() -> void:
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    var source := (load(HUD_PATH + "Player and Party Panel Source.png") as Texture2D).get_image().get_region(Rect2i(307, 148, 1327, 513))
    source.resize(220, 85, Image.INTERPOLATE_NEAREST)
    party_background = ImageTexture.create_from_image(source)
    for i in range(4):
        _make_party_row(i)
    status_group = Control.new()
    status_group.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(status_group)
    for i in range(8):
        var pos := Vector2((1 - i % 2) * SLOT_STEP, floori(float(i) / 2.0) * SLOT_STEP)
        var frame := _image(status_group, _atlas("Status Effect Slot Source.png", Rect2(325, 317, 612, 613)), pos, Vector2.ONE * SLOT_SIZE)
        var icon := _image(status_group, null, pos + Vector2.ONE * 5, Vector2.ONE * (SLOT_SIZE - 10))
        var label := _text(status_group, "", pos + Vector2(0, SLOT_SIZE - 24), Vector2(SLOT_SIZE, 22), 16)
        label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
        var symbol := _text(status_group, "", pos + Vector2(0, 6), Vector2(SLOT_SIZE, SLOT_SIZE - 28), 18)
        symbol.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        symbol.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
        status_slots.append({"frame": frame, "icon": icon, "label": label, "symbol": symbol})
    detail_panel = Panel.new()
    detail_panel.size = DETAIL_SIZE
    detail_panel.visible = false
    detail_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var panel_image := (load("res://assets/ui/shared/leather_panel.png") as Texture2D).get_image().get_region(Rect2i(59, 90, 1656, 706))
    panel_image.resize(331, 141, Image.INTERPOLATE_LANCZOS)
    var style := StyleBoxTexture.new()
    style.texture = ImageTexture.create_from_image(panel_image)
    style.texture_margin_left = 20
    style.texture_margin_right = 20
    style.texture_margin_top = 17
    style.texture_margin_bottom = 17
    detail_panel.add_theme_stylebox_override("panel", style)
    status_group.add_child(detail_panel)
    var top_left := Vector2.ONE * DETAIL_PADDING
    var title_pos := top_left + Vector2(DETAIL_ICON_SIZE + DETAIL_GAP, 0)
    var timer_pos := Vector2(DETAIL_SIZE.x - DETAIL_PADDING - DETAIL_TIMER_WIDTH, DETAIL_PADDING)
    var body_pos := top_left + Vector2(0, DETAIL_ICON_SIZE + DETAIL_GAP)
    detail_icon = _image(detail_panel, null, top_left, Vector2.ONE * DETAIL_ICON_SIZE)
    detail_title = _text(detail_panel, "", title_pos, Vector2(timer_pos.x - title_pos.x - DETAIL_GAP, DETAIL_ICON_SIZE), 20)
    detail_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    detail_body = _text(detail_panel, "", body_pos, DETAIL_SIZE - top_left - body_pos, 17)
    detail_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    detail_time = _text(detail_panel, "", timer_pos, Vector2(DETAIL_TIMER_WIDTH, 24), 18)
    detail_time.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

func _atlas(filename: String, region: Rect2) -> AtlasTexture:
    var atlas := AtlasTexture.new()
    atlas.atlas = load(HUD_PATH + filename) as Texture2D
    atlas.region = region
    return atlas

func _image(parent: Node, texture: Texture2D, pos: Vector2, dimensions: Vector2) -> TextureRect:
    var node := TextureRect.new()
    node.position = pos
    node.size = dimensions
    node.texture = texture
    node.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    node.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    node.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    node.mouse_filter = Control.MOUSE_FILTER_IGNORE
    parent.add_child(node)
    return node

func _text(parent: Node, text: String, pos: Vector2, dimensions: Vector2, font_size: int) -> Label:
    var node := Label.new()
    node.text = text
    node.position = pos
    node.size = dimensions
    node.add_theme_font_size_override("font_size", font_size)
    node.add_theme_color_override("font_color", Color("f7dfb5"))
    node.add_theme_color_override("font_outline_color", Color.BLACK)
    node.add_theme_constant_override("outline_size", 3)
    node.mouse_filter = Control.MOUSE_FILTER_IGNORE
    parent.add_child(node)
    return node

func _make_party_row(index: int) -> void:
    var row := Control.new()
    row.position = Vector2(10, 8 + index * 90)
    var row_width := ROW_SIZE.x * row_width_factor
    var bar_width := BAR_WIDTH + (row_width - ROW_SIZE.x)
    row.size = Vector2(row_width, ROW_SIZE.y)
    row.visible = false
    row.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(row)
    var background := NinePatchRect.new()
    background.texture = party_background
    background.size = row.size
    background.patch_margin_left = 78
    background.patch_margin_right = 12
    background.patch_margin_top = 8
    background.patch_margin_bottom = 8
    background.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    background.mouse_filter = Control.MOUSE_FILTER_IGNORE
    row.add_child(background)
    var portrait := PORTRAIT.new()
    row.add_child(portrait)
    portrait.fit_party_panel()
    var name_label := _text(row, "", Vector2(NAME_X, 12), Vector2(row_width - 95, 23), 13)
    name_label.clip_text = true
    name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
    var track := NinePatchRect.new()
    # Reuse the card's original frame so the border grows with the health bar.
    var frame_image := party_background.get_image().get_region(Rect2i(83, 54, 125, 16))
    track.texture = ImageTexture.create_from_image(frame_image)
    track.patch_margin_left = 5
    track.patch_margin_right = 5
    track.patch_margin_top = 4
    track.patch_margin_bottom = 4
    track.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    track.position = Vector2(84, 52)
    track.size = Vector2(bar_width, 20)
    track.mouse_filter = Control.MOUSE_FILTER_IGNORE
    row.add_child(track)
    var health := ColorRect.new()
    health.color = Color("355d38")
    health.position = Vector2(2, 2.5)
    health.size = Vector2(bar_width - 4, 15)
    health.mouse_filter = Control.MOUSE_FILTER_IGNORE
    track.add_child(health)
    var shield := ColorRect.new()
    shield.position = Vector2(2, 2.5)
    shield.size = Vector2.ZERO
    shield.color = Color("e5ba4f")
    shield.mouse_filter = Control.MOUSE_FILTER_IGNORE
    track.add_child(shield)
    var value_label := _text(track, "", Vector2.ZERO, track.size, 13)
    value_label.add_theme_color_override("font_outline_color", Color("17180e"))
    value_label.add_theme_constant_override("outline_size", 2)
    value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    value_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    party_rows.append({"row": row, "name": name_label, "value": value_label, "track": track, "health": health,
        "shield": shield, "portrait": portrait, "seat": 0, "badge": null})

func set_party(index: int, data: Dictionary) -> void:
    var row: Dictionary = party_rows[index]
    row.row.visible = not data.is_empty()
    row.portrait.texture = data.get("portrait")
    if data.is_empty():
        return
    row.name.text = data.get("name", "")
    var seat := int(data.get("seat", 0))
    if seat != row.seat:
        if is_instance_valid(row.badge):
            row.row.remove_child(row.badge)
            row.badge.queue_free()
            row.badge = null
        row.seat = seat
        var name_offset := 0.0
        if seat in [1, 2, 3, 4]:
            row.badge = BADGES.create(seat, "P%d" % seat, 11)
            row.badge.position = Vector2(NAME_X, 12)
            row.badge.size = Vector2(SEAT_BADGE_WIDTH, 19)
            row.row.add_child(row.badge)
            name_offset = SEAT_BADGE_WIDTH + SEAT_BADGE_GAP
        row.name.add_theme_font_size_override("font_size", 12 if name_offset > 0.0 else 13)
        row.name.position.x = NAME_X + name_offset
        row.name.size.x = row.row.size.x - row.name.position.x - 11.0
    var state: String = data.get("state", "alive")
    var has_health := data.has("health") and data.has("max_health") and float(data.max_health) > 0.0
    row.track.visible = true
    row.health.visible = state == "alive" and has_health
    row.shield.visible = state == "alive" and has_health and float(data.get("shield", 0.0)) > 0.0
    if row.shield.visible:
        row.shield.size = Vector2((row.track.size.x - 4.0) * clampf(float(data.shield) / float(data.max_health), 0.0, 1.0), 15)
        row.shield.position.x = 2.0 + row.track.size.x - 4.0 - row.shield.size.x
    if row.health.visible:
        row.health.size.x = (row.track.size.x - 4.0) * clampf(float(data.health) / float(data.max_health), 0.0, 1.0)
        row.value.text = "%d / %d" % [roundi(data.health), roundi(data.max_health)]
        if row.shield.visible:
            row.value.text += " + %d" % roundi(data.shield)
    elif state != "alive":
        row.value.text = state.to_upper() + ("  %ds" % ceili(float(data.revive_seconds)) if data.has("revive_seconds") else "")
    else:
        row.value.text = "HP unavailable"

func set_effects(effects: Array) -> void:
    var shown := mini(effects.size(), 8)
    if shown != shown_statuses:
        shown_statuses = shown
        _layout_status_slots()
    var held_found := false
    for i in range(8):
        var slot: Dictionary = status_slots[i]
        var show_slot := i < shown
        slot.frame.visible = show_slot
        slot.icon.visible = show_slot
        slot.label.visible = show_slot
        slot.symbol.hide()
        if not show_slot:
            continue
        if effects.size() > 8 and i == 7:
            slot.icon.texture = null
            slot.label.text = "+%d" % (effects.size() - 7)
        else:
            var effect: Dictionary = effects[i]
            var path: String = effect.get("icon", "")
            slot.icon.texture = load(path) as Texture2D if not path.is_empty() else null
            slot.symbol.text = effect.get("symbol", "")
            slot.symbol.visible = slot.icon.texture == null and not slot.symbol.text.is_empty()
            var remaining_text := "%ds" % ceili(float(effect.seconds)) if effect.has("seconds") else ""
            slot.label.text = ("%d " % int(effect.stacks) if int(effect.get("stacks", 0)) > 0 else "") + remaining_text
            if not held_effect.is_empty() and effect.get("id", effect.icon) == held_effect:
                held_found = true
                detail_panel.position = _detail_position(slot.frame.position.y)
                detail_icon.texture = slot.icon.texture
                detail_title.text = effect.get("name", "Status")
                detail_body.text = effect.get("description", "")
                detail_time.text = remaining_text
                detail_panel.visible = true
    if not held_effect.is_empty() and not held_found:
        end_status_hold(held_pointer)

func _detail_position(slot_y: float) -> Vector2:
    var origin := Vector2(-DETAIL_SIZE.x - DETAIL_SLOT_GAP, slot_y)
    if is_instance_valid(encounter_panel):
        var panel_bounds := encounter_panel.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, encounter_panel.size)
        var bounds := status_group.get_global_transform_with_canvas().affine_inverse() * panel_bounds
        if Rect2(origin, DETAIL_SIZE).intersects(bounds.grow(DETAIL_SLOT_GAP)):
            origin.y = bounds.end.y + DETAIL_SLOT_GAP
    var available := Rect2(safe_bounds.position - status_group.position, safe_bounds.size)
    if available.has_area():
        var start := available.position + Vector2.ONE * 4.0
        var end := (available.end - DETAIL_SIZE - Vector2.ONE * 4.0).max(start)
        origin = origin.clamp(start, end)
    return origin

func begin_status_hold(pointer: int, point: Vector2, effects: Array) -> void:
    if held_pointer != -999:
        return
    for i in range(mini(effects.size(), 8)):
        if effects.size() > 8 and i == 7:
            continue
        var frame: Control = status_slots[i].frame
        var local_point := frame.get_global_transform_with_canvas().affine_inverse() * point
        if Rect2(Vector2.ZERO, frame.size).has_point(local_point):
            held_pointer = pointer
            held_effect = effects[i].get("id", effects[i].icon)
            set_effects(effects)
            return

func end_status_hold(pointer: int) -> void:
    if pointer == held_pointer:
        held_pointer = -999
        held_effect = ""
        detail_panel.visible = false

func set_safe_bounds(bounds: Rect2) -> void:
    safe_bounds = bounds
    _layout_status_slots()

func _layout_status_slots() -> void:
    var columns := 1 if safe_bounds.size.x < 1120.0 and shown_statuses <= 4 else 2
    if columns != status_columns:
        status_columns = columns
        for i in status_slots.size():
            var slot: Dictionary = status_slots[i]
            var slot_position := Vector2((columns - 1 - i % columns) * SLOT_STEP, floori(float(i) / columns) * SLOT_STEP)
            slot.frame.position = slot_position
            slot.icon.position = slot_position + Vector2.ONE * 5
            slot.label.position = slot_position + Vector2(0, SLOT_SIZE - 24)
            slot.symbol.position = slot_position + Vector2(0, 6)
    status_group.position = Vector2(safe_bounds.end.x - 4.0 - SLOT_SIZE - (columns - 1) * SLOT_STEP, safe_bounds.position.y + 10.0)
