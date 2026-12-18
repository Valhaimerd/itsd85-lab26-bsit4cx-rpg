extends Control

signal character_confirmed(character: String)
signal practice_confirmed(class_id: StringName)
signal selection_cancelled
signal loading_requested(assignments: Dictionary)
signal selection_countdown_finished

const SelectionState = preload("res://scripts/ui/character_selection_state.gd")
const BASE_STATS = preload("res://scripts/character_base_stats.gd")
const STAT_ICON = preload("res://scripts/ui/combat_stat_icon.gd")
const BADGES := preload("res://scripts/ui/player_badge_style.gd")
const PORTRAIT := preload("res://scripts/ui/character_portrait.gd")
const REFINEMENT := "res://assets/ui/character_selection/refinement/"
const PANEL_FRAME_STEPS := Vector2(3.0, 6.0)
const LEATHER_PANEL_PATH := "res://assets/ui/shared/leather_panel.png"
const LEATHER_PANEL_REGION := Rect2i(59, 90, 1656, 706)
@export var preview_outside_dismiss := false

const CATALOG = preload("res://scripts/character_catalog.gd")
const NAMES := CATALOG.NAMES
const CLASS_IDS := CATALOG.IDS
const NODE_NAMES := CATALOG.NODE_NAMES
const ATTRIBUTE_NAMES := ["HP", "Movement Speed", "Magic Damage", "Physical Damage", "Armor"]
const ATTRIBUTE_COLORS := [
    Color("add18f"), Color("a9d8ee"), Color("c7b1dd"), Color("f1bb84"), Color("c4c4c4"),
]
const LORE := CATALOG.LORE
const LOADOUTS := CATALOG.SKILL_NAMES
const SKILL_DETAILS = preload("res://scripts/ui/character_skill_details.gd")
const DETAIL_NEUTRAL := Color("f4d5a0")
# Order matches CharacterSkillDetails.Recipient.
const DETAIL_COLORS := [DETAIL_NEUTRAL, Color("f49b96"), Color("b8db9f"), Color("b8db9f")]

var selected := 0
var inspected := 0
var portraits: Array[Button] = []
var portrait_scroll: ScrollContainer
var portrait_grid: GridContainer
var practice_mode := false
var practice_starting_index := -1
var rows: Array[Button] = []
var previews: Array[SpriteFrames] = []
var preview: AnimatedSprite2D
var class_label: Label
var detail_name: Label
var detail_description: Label
var detail_icon: TextureRect
var detail_card: Panel
var detail_categories: HFlowContainer
var detail_grid: GridContainer
var detail_scroll: ScrollContainer
var details_button: Button
var skill_popup: Panel
var skill_popup_title: Label
var skill_popup_icon: TextureRect
var skill_popup_close: Button
var skill_popup_scroll: ScrollContainer
var skill_popup_rows: VBoxContainer
var selection_bounds: Rect2
var forest: TextureRect
var content: Control
var leather_panel: StyleBoxTexture
var leather_button: StyleBoxTexture
var portrait_frame_skin: StyleBoxTexture
var panel_frame_skin: StyleBoxTexture
var slot_frame_skin: StyleBoxTexture
var skill_icon_mask: ShaderMaterial
var popup_skin: StyleBoxTexture
var selection_state = SelectionState.new()
var player_ids: Array = [1]
var local_player_id = 1
var multiplayer_selection := false
var available_classes = null
var ready_button: Button
var timer_label: Label
var timer_plate: Panel
var badge_groups: Array = []
var popup_layer: Control
var popup_panel: Panel
var popup_text: Label
var popup_action: Button
var popup_kind := ""
var last_phase := ""
var loading_clock := 0.0
var layout_items: Array[Dictionary] = []
var left_column: Panel
var center_column: Panel
var right_column: Panel
var preview_stage: Panel
var character_details: Panel
var skins_panel: Panel
var skin_portrait: TextureRect
var attribute_values: Array[Label] = []
var lore_text: Label
var back_button: Button
var background: TextureRect
var vignette: ColorRect
var lan_session: Node
var lan_snapshot: Dictionary = {}
var lan_by_seat: Dictionary = {}
var lan_pending_choice := -1
var countdown_layer: ColorRect
var countdown_number: Label

func configure_lan(session: Node) -> void:
    assert(not is_node_ready())
    lan_session = session
    multiplayer_selection = true

func configure_players(ids: Array, local_id) -> void:
    assert(not is_node_ready() and ids.has(local_id))
    player_ids = ids.duplicate()
    local_player_id = local_id
    multiplayer_selection = true

func configure_available_classes(classes: Array) -> void:
    assert(not is_node_ready())
    available_classes = classes.duplicate()

func configure_practice(available_indices: Array[int], starting_index: int = -1) -> void:
    configure_available_classes(available_indices)
    practice_mode = true
    practice_starting_index = starting_index

func show_practice_error() -> void:
    _show_popup("notice", "This class fixture could not be loaded. Choose another class.")

func _ready() -> void:
    texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    leather_panel = _leather_style(LEATHER_PANEL_PATH, LEATHER_PANEL_REGION, Vector2i(331, 141), Vector2(20, 17))
    leather_button = _leather_style("res://assets/ui/shared/leather_button.png", Rect2i(133, 142, 1907, 436), Vector2i(381, 87), Vector2(19, 16))
    var portrait_frame_art := REFINEMENT + "Portrait Frame Source.png"
    var portrait_frame_region := Rect2i(89, 80, 1086, 1083)
    portrait_frame_skin = _leather_style(portrait_frame_art, portrait_frame_region, Vector2i(96, 96), Vector2(10, 10))
    panel_frame_skin = _leather_style(portrait_frame_art, portrait_frame_region, Vector2i(64, 64), Vector2(8, 8))
    panel_frame_skin.draw_center = false
    panel_frame_skin.modulate_color = Color("e0c9ae")
    slot_frame_skin = _leather_style(REFINEMENT + "Skill Slot Frame Source.png", Rect2i(129, 108, 1001, 1010), Vector2i(96, 96), Vector2(10, 10))
    var slot_shader := Shader.new()
    slot_shader.code = """shader_type canvas_item;
varying vec2 local_pos;
void vertex() { local_pos = VERTEX; }
void fragment() {
    vec2 point = local_pos + vec2(5.0);
    vec2 edge = min(point, vec2(66.0) - point);
    if ((edge.x < 6.6 && edge.y < 10.56) ||
        (edge.y < 6.6 && edge.x < 10.56)) {
        discard;
    }
}"""
    skill_icon_mask = ShaderMaterial.new()
    skill_icon_mask.shader = slot_shader
    popup_skin = _leather_style(REFINEMENT + "Popup Panel Source.png", Rect2i(76, 107, 1622, 672), Vector2i(405, 168), Vector2(24, 24))
    var body = CATALOG.MANIFEST.read(CATALOG.BODY_MANIFEST)
    if not body is Dictionary:
        return
    for index in CLASS_IDS.size():
        var frames := CATALOG.idle_preview(index, body)
        if frames == null:
            return
        previews.append(frames)
    content = Control.new()
    content.size = Vector2(1280, 720)
    add_child(content)
    background = TextureRect.new()
    background.position = Vector2.ZERO
    background.size = content.size
    background.texture = load("res://assets/ui/character_selection/menu_forest_base.png") as Texture2D
    background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
    background.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
    var blur := Shader.new()
    blur.code = "shader_type canvas_item; void fragment() { vec2 p=TEXTURE_PIXEL_SIZE*5.0; vec4 c=texture(TEXTURE,UV)*4.0; c+=texture(TEXTURE,UV+vec2(p.x,0.0))*2.0; c+=texture(TEXTURE,UV-vec2(p.x,0.0))*2.0; c+=texture(TEXTURE,UV+vec2(0.0,p.y))*2.0; c+=texture(TEXTURE,UV-vec2(0.0,p.y))*2.0; c+=texture(TEXTURE,UV+p)+texture(TEXTURE,UV-p)+texture(TEXTURE,UV+vec2(p.x,-p.y))+texture(TEXTURE,UV+vec2(-p.x,p.y)); COLOR=c/16.0; }"
    var blur_material := ShaderMaterial.new()
    blur_material.shader = blur
    background.material = blur_material
    background.mouse_filter = Control.MOUSE_FILTER_IGNORE
    content.add_child(background)
    left_column = _panel(Rect2(10, 10, 390, 700), Color("41131b"))
    center_column = _panel(Rect2(410, 10, 435, 700), Color("20191a"))
    right_column = _panel(Rect2(855, 10, 415, 700), Color("41131b"))
    for column in [left_column, center_column, right_column]:
        _add_panel_frame(column)
    portrait_scroll = ScrollContainer.new()
    portrait_scroll.name = "PortraitScroll"
    portrait_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    portrait_scroll.follow_focus = true
    content.add_child(portrait_scroll)
    portrait_grid = GridContainer.new()
    portrait_grid.columns = 3
    portrait_grid.mouse_filter = Control.MOUSE_FILTER_PASS
    portrait_grid.add_theme_constant_override("h_separation", 10)
    portrait_grid.add_theme_constant_override("v_separation", 10)
    portrait_scroll.add_child(portrait_grid)
    portraits.resize(CLASS_IDS.size())
    badge_groups.resize(CLASS_IDS.size())
    for id in CATALOG.DISPLAY_ORDER:
        var i := CLASS_IDS.find(id)
        var button := _button(Rect2(0, 0, 118, 118), "", portrait_grid)
        button.mouse_filter = Control.MOUSE_FILTER_PASS
        button.set_meta("class_id", id)
        button.accessibility_name = NAMES[i]
        for state in ["normal", "hover", "pressed", "disabled"]:
            button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
        var portrait := PORTRAIT.new()
        portrait.name = "Portrait"
        portrait.texture = CATALOG.default_portrait(i, body, previews[i])
        button.add_child(portrait)
        portrait.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
        var border := Panel.new()
        border.name = "PortraitBorder"
        border.size = button.size
        border.mouse_filter = Control.MOUSE_FILTER_IGNORE
        border.add_theme_stylebox_override("panel", portrait_frame_skin)
        button.add_child(border)
        var group: Array = []
        for j in range(4):
            var badge := BADGES.create(j + 1, "", 14 if lan_session != null else 12)
            badge.position = Vector2(4, 4)
            badge.size = Vector2(78, 21)
            badge.visible = false
            button.add_child(badge)
            group.append(badge)
        badge_groups[i] = group
        button.pressed.connect(_choose.bind(i))
        portraits[i] = button
    preview_stage = _panel(Rect2(425, 24, 405, 350), Color("101d25"))
    preview_stage.clip_contents = true
    forest = TextureRect.new()
    forest.name = "ForestBackground"
    forest.position = Vector2(2, 2)
    forest.size = preview_stage.size - Vector2(4, 4)
    forest.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    forest.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
    forest.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    forest.mouse_filter = Control.MOUSE_FILTER_IGNORE
    forest.texture = load("res://assets/ui/character_selection/character_selection_forest_v2.png")
    var forest_mask := PORTRAIT.create_mask()
    forest_mask.set_shader_parameter("corner_steps", PANEL_FRAME_STEPS - forest.position)
    forest.material = forest_mask
    preview_stage.add_child(forest)
    preview = AnimatedSprite2D.new()
    preview.position = Vector2(202, 225)
    preview.scale = Vector2(2.25, 2.25)
    preview.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    preview_stage.add_child(preview)
    _add_panel_frame(preview_stage)
    class_label = _label(Rect2(430, 376, 395, 46), "", 29, HORIZONTAL_ALIGNMENT_CENTER)
    _build_character_details()
    _build_skins()
    var back_caption := "Cancel"
    if lan_session != null:
        back_caption = "Back" if lan_session.is_host() else "Leave Party"
    back_button = _button(Rect2(425, 636, 192, 54), back_caption)
    back_button.pressed.connect(func():
        if selection_cancelled.get_connections().is_empty():
            _show_popup("notice", "Map navigation is not connected in this preview.")
        selection_cancelled.emit())
    ready_button = _button(Rect2(634, 636, 196, 54), "Ready")
    ready_button.pressed.connect(_toggle_ready)
    timer_plate = _panel(Rect2(500, 24, 255, 39), Color("2b1918"))
    timer_plate.add_theme_stylebox_override("panel", _leather_style(REFINEMENT + "Timer Plate Source.png", Rect2i(102, 162, 1968, 386), Vector2i(394, 77), Vector2(24, 16)))
    timer_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
    timer_label = Label.new()
    timer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    timer_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    timer_label.add_theme_font_size_override("font_size", 18)
    timer_label.add_theme_color_override("font_color", Color("ffe1aa"))
    timer_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
    timer_plate.add_child(timer_label)
    timer_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    _build_skill_details()
    for i in range(5):
        var y := 283 + i * 84
        _panel(Rect2(870, y, 385, 78), Color("2b1918"))
        _label(Rect2(885, y + 25, 115, 28), ["Tier I", "Tier II", "Tier III", "Passive", "Weapon"][i], 18)
        var button := _button(Rect2(1006, y + 6, 66, 66), "")
        _add_slot_icon(button)
        button.add_to_group("character_skill_slot")
        _add_slot_frame(button)
        var index := i
        button.pressed.connect(func(): _inspect(index))
        rows.append(button)
        for j in range(2):
            var empty := _button(Rect2(1083 + j * 72, y + 6, 62, 66), "")
            empty.disabled = true
            empty.add_to_group("character_skill_slot")
            _add_slot_frame(empty)
    vignette = ColorRect.new()
    vignette.size = Vector2(1280, 720)
    vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var shader := Shader.new()
    shader.code = "shader_type canvas_item; void fragment() { float e = max(abs(UV.x - 0.5) * 2.0, abs(UV.y - 0.5) * 2.0); COLOR = vec4(0.0, 0.0, 0.0, smoothstep(0.75, 1.1, e) * 0.28); }"
    var vignette_material := ShaderMaterial.new()
    vignette_material.shader = shader
    vignette.material = vignette_material
    content.add_child(vignette)
    for child in content.get_children():
        if child is Control and child not in [background, vignette, portrait_scroll]:
            layout_items.append({"node": child, "position": child.position, "size": child.size})
    _build_popup()
    resized.connect(_layout)
    get_viewport().size_changed.connect(_layout)
    if lan_session != null:
        _build_lan_ui()
        _configure_lan_selection()
        _layout()
        return
    selection_state.changed.connect(_refresh_selection)
    selection_state.loading_requested.connect(func(assignments):
        character_confirmed.emit(NAMES[assignments[local_player_id]])
        loading_requested.emit(assignments))
    selection_state.setup(player_ids, available_classes, multiplayer_selection)
    for i in range(portraits.size()):
        portraits[i].disabled = i not in selection_state.available_classes
    if not selection_state.available_classes.is_empty():
        var first: int = selection_state.available_classes[0]
        if practice_starting_index in selection_state.available_classes:
            first = practice_starting_index
        selection_state.choose(local_player_id, first)
        _select(first)
        if practice_mode:
            portraits[first].grab_focus()
    else:
        _select(0)
        ready_button.disabled = true
    _layout()

func _build_skill_details() -> void:
    detail_card = _panel(Rect2(870, 25, 385, 250), Color("2b1918"))
    detail_card.name = "SkillDetails"
    detail_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
    detail_icon = TextureRect.new()
    detail_icon.position = Vector2(14, 10)
    detail_icon.size = Vector2(56, 56)
    detail_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    detail_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    detail_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    detail_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
    detail_card.add_child(detail_icon)
    detail_name = _label(Rect2(80, 9, 194, 28), "", 22, HORIZONTAL_ALIGNMENT_LEFT, detail_card)
    detail_name.mouse_filter = Control.MOUSE_FILTER_IGNORE
    detail_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    details_button = _button(Rect2(282, 9, 88, 40), "Details", detail_card, false)
    details_button.name = "OpenSkillDetails"
    details_button.accessibility_name = "Open details for the selected skill"
    details_button.add_theme_font_size_override("font_size", 16)
    details_button.pressed.connect(_show_skill_popup)
    detail_categories = HFlowContainer.new()
    detail_categories.name = "Categories"
    detail_categories.position = Vector2(80, 51)
    detail_categories.size = Vector2(289, 0)
    detail_categories.add_theme_constant_override("h_separation", 5)
    detail_categories.add_theme_constant_override("v_separation", 3)
    detail_categories.mouse_filter = Control.MOUSE_FILTER_IGNORE
    detail_card.add_child(detail_categories)

    detail_scroll = ScrollContainer.new()
    detail_scroll.name = "SkillReadings"
    detail_scroll.position = Vector2(15, 68)
    detail_scroll.size = Vector2(355, 174)
    _configure_skill_scroll(detail_scroll, "Skill readings and description")
    detail_card.add_child(detail_scroll)

    var body := VBoxContainer.new()
    body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    body.mouse_filter = Control.MOUSE_FILTER_IGNORE
    body.add_theme_constant_override("separation", 4)
    detail_scroll.add_child(body)
    detail_grid = GridContainer.new()
    detail_grid.name = "Readings"
    detail_grid.columns = 3
    detail_grid.add_theme_constant_override("h_separation", 7)
    detail_grid.add_theme_constant_override("v_separation", 5)
    detail_grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
    body.add_child(detail_grid)
    var divider := HSeparator.new()
    var line := StyleBoxLine.new()
    line.color = Color("94613c")
    line.thickness = 1
    divider.add_theme_stylebox_override("separator", line)
    body.add_child(divider)
    detail_description = Label.new()
    detail_description.name = "Description"
    detail_description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    detail_description.add_theme_font_size_override("font_size", 14)
    detail_description.add_theme_constant_override("line_spacing", 0)
    detail_description.add_theme_color_override("font_color", DETAIL_NEUTRAL)
    body.add_child(detail_description)
    detail_categories.resized.connect(_layout_skill_header)

func _skill_category(text: String) -> PanelContainer:
    var chip := PanelContainer.new()
    chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var style := StyleBoxFlat.new()
    style.bg_color = Color("351f1b")
    style.border_color = Color("986840")
    style.set_border_width_all(1)
    style.set_corner_radius_all(2)
    style.content_margin_left = 6
    style.content_margin_right = 6
    chip.add_theme_stylebox_override("panel", style)
    var label := Label.new()
    label.text = text
    label.add_theme_font_size_override("font_size", 13)
    label.add_theme_color_override("font_color", DETAIL_NEUTRAL)
    chip.add_child(label)
    return chip

func _skill_reading(data: Array, expanded := false) -> HBoxContainer:
    var tile := HBoxContainer.new()
    tile.add_theme_constant_override("separation", 10 if expanded else 5)
    tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    tile.custom_minimum_size.y = 44 if expanded else 27
    tile.mouse_filter = Control.MOUSE_FILTER_PASS
    var ink: Color = DETAIL_COLORS[int(data[1])]
    var caption: String = data[2]
    var full_value: String = data[3]
    var value_text := full_value if expanded else full_value.replace(" units", " p").replace(" count", " n")
    if caption == "Cast":
        caption = "Cast time"
    match int(data[1]):
        SKILL_DETAILS.Recipient.ENEMY:
            if not caption.begins_with("Enemy "):
                caption += " · Enemy"
        SKILL_DETAILS.Recipient.SELF:
            if not caption.begins_with("Self "):
                caption += " · Self"
        SKILL_DETAILS.Recipient.ALLY:
            if not caption.begins_with("Party ") and not caption.begins_with("Ally/self ") and not caption.ends_with("ally or self"):
                caption += " · Ally or self"
    tile.tooltip_text = "%s: %s" % [caption, value_text]
    var icon := STAT_ICON.new(data[0], ink, 24.0 if expanded else 18.0)
    icon.name = "Icon"
    icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    tile.add_child(icon)

    if expanded:
        var label := _label(Rect2(), caption, 17, HORIZONTAL_ALIGNMENT_LEFT, tile)
        label.name = "Caption"
        label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
        label.mouse_filter = Control.MOUSE_FILTER_IGNORE
        label.add_theme_color_override("font_color", ink)
    var value := _label(Rect2(), value_text, 17 if expanded else 15, HORIZONTAL_ALIGNMENT_RIGHT if expanded else HORIZONTAL_ALIGNMENT_LEFT, tile)
    value.name = "Value"
    value.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    value.mouse_filter = Control.MOUSE_FILTER_IGNORE
    value.add_theme_color_override("font_color", ink)
    if not expanded:
        value.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    value.accessibility_name = "%s: %s" % [caption, full_value]
    return tile

func _layout_skill_header() -> void:
    detail_name.size.y = maxf(28.0, detail_name.get_minimum_size().y)
    detail_categories.position.y = maxf(details_button.get_rect().end.y + 2.0, detail_name.get_rect().end.y + 3.0)
    detail_scroll.position.y = maxf(75.0, detail_categories.get_rect().end.y + 5.0)
    detail_scroll.size.y = detail_card.size.y - detail_scroll.position.y - 9.0

func _configure_skill_scroll(scroll: ScrollContainer, description: String) -> void:
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    scroll.scroll_deadzone = 8
    scroll.accessibility_name = description
    scroll.gui_input.connect(_scroll_skill_readings.bind(scroll))
    var bar := scroll.get_v_scroll_bar()
    bar.changed.connect(_update_skill_scroll_focus.bind(scroll))
    bar.focus_mode = Control.FOCUS_NONE
    var track := StyleBoxFlat.new()
    track.bg_color = Color("261512")
    track.content_margin_left = 2
    track.content_margin_right = 2
    var thumb := StyleBoxFlat.new()
    thumb.bg_color = Color("aa7449")
    thumb.content_margin_left = 2
    thumb.content_margin_right = 2
    bar.add_theme_stylebox_override("scroll", track)
    for state in ["grabber", "grabber_highlight", "grabber_pressed"]:
        bar.add_theme_stylebox_override(state, thumb)

func _update_skill_scroll_focus(scroll: ScrollContainer) -> void:
    var bar := scroll.get_v_scroll_bar()
    var can_scroll := bar.max_value > bar.page + 1.0
    if not can_scroll and scroll.has_focus():
        (rows[inspected] if scroll == detail_scroll else skill_popup_close).grab_focus()
    scroll.focus_mode = Control.FOCUS_ALL if can_scroll else Control.FOCUS_NONE

func _scroll_skill_readings(event: InputEvent, scroll: ScrollContainer) -> void:
    if not scroll.has_focus():
        return
    if event.is_action_pressed("ui_up", true):
        scroll.scroll_vertical -= 44
        scroll.accept_event()
    elif event.is_action_pressed("ui_down", true):
        scroll.scroll_vertical += 44
        scroll.accept_event()

func _build_character_details() -> void:
    const ATTRIBUTE_SHADOW := Color("2b1918")
    var attribute_card := Panel.new()
    attribute_card.name = "AttributeCard"
    attribute_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var attribute_skin := _leather_style(LEATHER_PANEL_PATH, LEATHER_PANEL_REGION, Vector2i(166, 71), Vector2(10, 9))
    attribute_card.add_theme_stylebox_override("panel", attribute_skin)
    preview_stage.add_child(attribute_card)
    attribute_card.anchor_left = 0.5
    attribute_card.anchor_right = 0.5
    attribute_card.anchor_top = 1.0
    attribute_card.anchor_bottom = 1.0
    attribute_card.offset_left = -170.0
    attribute_card.offset_right = 170.0
    attribute_card.offset_top = -50.0
    attribute_card.offset_bottom = -12.0
    var attributes := HBoxContainer.new()
    attributes.name = "Attributes"
    attributes.alignment = BoxContainer.ALIGNMENT_CENTER
    attributes.mouse_filter = Control.MOUSE_FILTER_IGNORE
    attribute_card.add_child(attributes)
    attributes.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    attributes.add_theme_constant_override("separation", 18)
    var kinds := [
        STAT_ICON.Kind.HEALTH, STAT_ICON.Kind.MOVEMENT, STAT_ICON.Kind.MAGIC,
        STAT_ICON.Kind.ATTACK, STAT_ICON.Kind.ARMOR,
    ]
    for index in range(kinds.size()):
        var ink: Color = ATTRIBUTE_COLORS[index]
        var reading := HBoxContainer.new()
        reading.mouse_filter = Control.MOUSE_FILTER_PASS
        reading.add_theme_constant_override("separation", 4)
        attributes.add_child(reading)
        var icon := STAT_ICON.new(kinds[index], ink, 18.0)
        icon.name = "Icon"
        icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
        reading.add_child(icon)
        var shadow := STAT_ICON.new(kinds[index], ATTRIBUTE_SHADOW, 18.0)
        shadow.position = Vector2(0, 1)
        shadow.show_behind_parent = true
        icon.add_child(shadow)
        var value := _label(Rect2(), "", 16, HORIZONTAL_ALIGNMENT_LEFT, reading)
        value.name = "Value"
        value.add_theme_color_override("font_color", ink)
        value.add_theme_color_override("font_outline_color", ATTRIBUTE_SHADOW)
        value.add_theme_constant_override("outline_size", 4)
        value.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
        value.mouse_filter = Control.MOUSE_FILTER_IGNORE
        attribute_values.append(value)

    character_details = _panel(Rect2(425, 426, 405, 112), Color("2b1918"))
    _label(Rect2(20, 14, 180, 28), "LORE", 19, HORIZONTAL_ALIGNMENT_LEFT, character_details)
    lore_text = _label(Rect2(20, 45, 365, 52), "", 17, HORIZONTAL_ALIGNMENT_LEFT, character_details)
    lore_text.name = "LoreText"
    lore_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    lore_text.anchor_right = 1.0
    lore_text.offset_right = -20.0

func _build_skins() -> void:
    skins_panel = _panel(Rect2(425, 548, 405, 78), Color("2b1918"))
    skins_panel.name = "Skins"
    _label(Rect2(20, 25, 90, 28), "Skins", 18, HORIZONTAL_ALIGNMENT_LEFT, skins_panel)
    var slots := HBoxContainer.new()
    slots.name = "Slots"
    slots.alignment = BoxContainer.ALIGNMENT_END
    slots.mouse_filter = Control.MOUSE_FILTER_IGNORE
    slots.add_theme_constant_override("separation", 8)
    skins_panel.add_child(slots)
    slots.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    slots.offset_left = 116.0
    slots.offset_right = -16.0
    slots.offset_top = 6.0
    slots.offset_bottom = -6.0
    var group := ButtonGroup.new()
    for index in range(3):
        var slot := _button(Rect2(), "", slots, false)
        slot.custom_minimum_size = Vector2(66, 66)
        slot.toggle_mode = true
        slot.button_group = group
        if index == 0:
            slot.button_pressed = true
            skin_portrait = PORTRAIT.new()
            skin_portrait.name = "Icon"
            slot.add_child(skin_portrait)
            skin_portrait.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
        else:
            slot.disabled = true
            slot.accessibility_name = "Future skin slot %d" % (index + 1)
        _add_slot_frame(slot)

func _add_slot_icon(button: Button) -> TextureRect:
    var icon := TextureRect.new()
    icon.name = "Icon"
    icon.position = Vector2(5, 5)
    icon.size = Vector2(56, 56)
    icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
    icon.material = skill_icon_mask
    button.add_child(icon)
    return icon

func _add_slot_frame(button: Button) -> void:
    for state in ["normal", "hover", "pressed", "disabled"]:
        var fill := StyleBoxFlat.new()
        fill.bg_color = Color("211617")
        button.add_theme_stylebox_override(state, fill)
    button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
    var frame := Panel.new()
    frame.name = "SlotFrame"
    frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
    frame.add_theme_stylebox_override("panel", slot_frame_skin)
    button.add_child(frame)
    frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    var refresh := func():
        var highlighted := button.has_focus() or button.is_hovered() or (button.toggle_mode and button.button_pressed)
        frame.modulate = Color(0.55, 0.55, 0.55) if button.disabled else (Color(1.6, 1.6, 1.6) if highlighted else Color.WHITE)
    button.focus_entered.connect(refresh)
    button.focus_exited.connect(refresh)
    button.mouse_entered.connect(refresh)
    button.mouse_exited.connect(refresh)
    refresh.call()

func _build_popup() -> void:
    popup_layer = Control.new()
    popup_layer.name = "SelectionPopup"
    popup_layer.z_index = 100
    add_child(popup_layer)
    popup_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    var backdrop := ColorRect.new()
    backdrop.name = "Backdrop"
    backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
    var shader := Shader.new()
    shader.code = "shader_type canvas_item; uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap; void fragment() { vec3 c = textureLod(screen_tex, SCREEN_UV, 3.0).rgb; COLOR = vec4(c * 0.55, 1.0); }"
    var blur_material := ShaderMaterial.new()
    blur_material.shader = shader
    backdrop.material = blur_material
    popup_layer.add_child(backdrop)
    backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    backdrop.gui_input.connect(func(event: InputEvent):
        if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
            _popup_outside_pressed()
        elif event is InputEventScreenTouch and event.pressed:
            _popup_outside_pressed())
    popup_panel = Panel.new()
    popup_panel.mouse_filter = Control.MOUSE_FILTER_STOP
    popup_panel.add_theme_stylebox_override("panel", popup_skin)
    popup_layer.add_child(popup_panel)
    popup_panel.set_anchors_preset(Control.PRESET_CENTER)
    popup_panel.offset_left = -250
    popup_panel.offset_top = -110
    popup_panel.offset_right = 250
    popup_panel.offset_bottom = 110
    popup_text = Label.new()
    popup_text.position = Vector2(30, 30)
    popup_text.size = Vector2(440, 95)
    popup_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    popup_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    popup_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    popup_text.add_theme_font_size_override("font_size", 23)
    popup_text.add_theme_color_override("font_color", Color("ffe1aa"))
    popup_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
    popup_panel.add_child(popup_text)
    popup_action = _button(Rect2(145, 145, 210, 52), "Close", popup_panel)
    popup_action.pressed.connect(func():
        if popup_kind == "loading":
            _toggle_ready()
        else:
            _dismiss_popup())
    _build_skill_popup()
    popup_layer.visible = false

func _build_skill_popup() -> void:
    skill_popup = Panel.new()
    skill_popup.name = "SkillIconDetails"
    skill_popup.add_theme_stylebox_override("panel", popup_skin)
    popup_layer.add_child(skill_popup)
    skill_popup.hide()
    skill_popup_icon = TextureRect.new()
    skill_popup_icon.position = Vector2(22, 18)
    skill_popup_icon.size = Vector2(44, 44)
    skill_popup_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    skill_popup_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    skill_popup_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    skill_popup_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
    skill_popup.add_child(skill_popup_icon)
    skill_popup_title = _label(Rect2(76, 15, 364, 49), "", 26, HORIZONTAL_ALIGNMENT_LEFT, skill_popup)
    skill_popup_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    skill_popup_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
    skill_popup_close = _button(Rect2(450, 18, 88, 42), "Close", skill_popup, false)
    skill_popup_close.name = "CloseSkillDetails"
    skill_popup_close.accessibility_name = "Close skill details"
    skill_popup_close.pressed.connect(_dismiss_popup)
    var header_rule := ColorRect.new()
    header_rule.position = Vector2(22, 72)
    header_rule.size = Vector2(516, 1)
    header_rule.color = Color("94613c")
    header_rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
    skill_popup.add_child(header_rule)

    skill_popup_scroll = ScrollContainer.new()
    skill_popup_scroll.position = Vector2(24, 78)
    _configure_skill_scroll(skill_popup_scroll, "Skill icon details")
    skill_popup.add_child(skill_popup_scroll)
    skill_popup_rows = VBoxContainer.new()
    skill_popup_rows.name = "IconReadings"
    skill_popup_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    skill_popup_rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
    skill_popup_rows.add_theme_constant_override("separation", 0)
    skill_popup_scroll.add_child(skill_popup_rows)

func _show_skill_popup() -> void:
    if not popup_kind.is_empty() or details_button.disabled:
        return
    var card := SKILL_DETAILS.for_slot(CLASS_IDS[selected], inspected)
    if card.is_empty():
        return
    for row in skill_popup_rows.get_children():
        skill_popup_rows.remove_child(row)
        row.queue_free()
    for reading in card[2]:
        skill_popup_rows.add_child(_skill_reading(reading, true))
    skill_popup_title.text = detail_name.text
    skill_popup_icon.texture = detail_icon.texture
    skill_popup.accessibility_name = "%s skill details" % detail_name.text
    skill_popup_scroll.scroll_vertical = 0
    popup_kind = "skill_details"
    popup_panel.hide()
    skill_popup.show()
    _layout_skill_popup(selection_bounds)
    content.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED
    popup_layer.show()
    skill_popup_close.grab_focus()

func _layout_skill_popup(available: Rect2) -> void:
    if popup_kind != "skill_details" or available.size.x <= 0.0 or available.size.y <= 0.0:
        return
    var factor := minf(1.0, minf(available.size.x / 608.0, available.size.y / 185.0))
    var height := minf(98.0 + 44.0 * skill_popup_rows.get_child_count(), available.size.y / factor - 36.0)
    skill_popup.size = Vector2(560, height)
    skill_popup.scale = Vector2.ONE * factor
    skill_popup.position = available.get_center() - skill_popup.size * factor * 0.5
    skill_popup_scroll.size = Vector2(512, height - 96.0)

func _input(event: InputEvent) -> void:
    if not event.is_action_pressed("ui_cancel"):
        return
    if popup_kind == "skill_details" or (practice_mode and not popup_kind.is_empty()):
        get_viewport().set_input_as_handled()
        _dismiss_popup()
    elif practice_mode:
        get_viewport().set_input_as_handled()
        selection_cancelled.emit()

func _show_popup(kind: String, message: String) -> void:
    if popup_kind == "skill_details":
        _dismiss_popup(false)
    popup_panel.show()
    popup_kind = kind
    loading_clock = 0.0
    popup_text.text = message
    popup_action.text = "Unready" if kind == "loading" else "Close"
    popup_layer.visible = true
    popup_action.grab_focus()

func _dismiss_popup(restore_focus := true) -> void:
    var closing_details := popup_kind == "skill_details"
    popup_layer.hide()
    popup_kind = ""
    if closing_details:
        skill_popup.hide()
        content.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_INHERITED
    var target := details_button if closing_details else ready_button
    if restore_focus and not target.disabled and target.is_visible_in_tree():
        target.grab_focus()


func _popup_outside_pressed() -> void:
    if popup_kind == "skill_details" or (preview_outside_dismiss and OS.is_debug_build()):
        _dismiss_popup()

func _process(delta: float) -> void:
    if lan_session != null:
        _update_lan_clock()
        return
    if popup_kind == "loading" and popup_layer.visible:
        loading_clock += maxf(delta, 0.0)
        popup_text.text = "Loading" + ".".repeat(int(loading_clock * 2.0) % 4)
    var previous_phase: String = selection_state.phase
    selection_state.advance(delta)
    if previous_phase == "countdown" and selection_state.phase == "started":
        selection_countdown_finished.emit()

func _choose(index: int) -> void:
    if lan_session != null:
        if lan_snapshot.get("phase") == "selecting" and not portraits[index].disabled:
            lan_pending_choice = index
            _select(index)
            lan_session.set_hovered_class(CLASS_IDS[index])
        return
    if selection_state.choose(local_player_id, index):
        _select(index)
    else:
        _show_popup("notice", "Unready before changing your character.")

func _toggle_ready() -> void:
    if practice_mode:
        if not ready_button.disabled and popup_kind.is_empty():
            practice_confirmed.emit(CLASS_IDS[selected])
        return
    if lan_session != null:
        if lan_snapshot.get("phase") == "selecting" and not ready_button.disabled:
            var player: Dictionary = selection_state.players.get(local_player_id, {})
            var should_lock := int(player.get("locked", -1)) == -1
            lan_session.set_class_ready(CLASS_IDS[selected], should_lock)
        return
    if not multiplayer and loading_requested.get_connections().is_empty():
        _show_popup("notice", "Open Singleplayer from the main menu to start a stage.")
        return
    var should_ready: bool = selection_state.players[local_player_id].locked == -1
    if not selection_state.set_ready(local_player_id, should_ready):
        _show_popup("notice", "That class is already locked by another player.")

func _refresh_selection() -> void:
    if not selection_state.players.has(local_player_id):
        return
    var player: Dictionary = selection_state.players[local_player_id]
    if selection_state.phase != last_phase:
        if popup_kind == "skill_details" and selection_state.phase != "selection":
            _dismiss_popup(false)
        if multiplayer_selection and selection_state.phase == "loading":
            _show_popup("loading", "Loading")
        elif popup_kind == "loading":
            _dismiss_popup()
        last_phase = selection_state.phase
    if player.preview >= 0 and player.preview != selected and lan_pending_choice == -1:
        _select(player.preview)
    ready_button.text = ("Unready" if player.locked != -1 else "Ready") if multiplayer_selection else ("Play Class" if practice_mode else "Start")
    ready_button.disabled = selection_state.phase in ["countdown", "started"] or (not multiplayer_selection and selection_state.phase == "loading") or selection_state.available_classes.is_empty()
    if lan_session == null:
        timer_plate.visible = multiplayer_selection
        details_button.disabled = selection_state.phase != "selection" or detail_grid.get_child_count() == 0
    if multiplayer_selection and lan_session == null:
        var locked := 0
        for entry in selection_state.players.values():
            locked += int(entry.locked != -1)
        if selection_state.phase == "selection":
            timer_label.text = "%d/%d Ready · %ds" % [locked, player_ids.size(), ceili(selection_state.remaining)]
        elif selection_state.phase == "loading":
            timer_label.text = "Loading…"
        else:
            timer_label.text = "Starting: %ds" % ceili(selection_state.remaining)
    for i in range(badge_groups.size()):
        var visible_count := 0
        for j in range(4):
            var badge: Panel = badge_groups[i][j]
            if practice_mode or (lan_session == null and j >= player_ids.size()):
                badge.visible = false
                continue
            var id: Variant = lan_by_seat.get(j + 1, -1) if lan_session != null else player_ids[j]
            if not selection_state.players.has(id):
                badge.visible = false
                continue
            var entry: Dictionary = selection_state.players[id]
            badge.visible = entry.locked == i or (entry.locked == -1 and entry.preview == i)
            if badge.visible:
                badge.position.y = 4 + visible_count * 21
                visible_count += 1
                badge.get_node("Text").text = "P%d READY" % (j + 1) if entry.locked == i else "P%d" % (j + 1)

func _build_lan_ui() -> void:
    countdown_layer = ColorRect.new()
    countdown_layer.name = "LANCountdown"
    countdown_layer.color = Color(0.08, 0.045, 0.035, 0.72)
    countdown_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
    countdown_layer.z_index = 30
    add_child(countdown_layer)
    countdown_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    countdown_layer.hide()
    countdown_number = Label.new()
    countdown_number.name = "Number"
    countdown_number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    countdown_number.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    countdown_number.mouse_filter = Control.MOUSE_FILTER_IGNORE
    countdown_number.add_theme_color_override("font_color", Color("ffe1aa"))
    countdown_number.add_theme_color_override("font_shadow_color", Color("110704"))
    countdown_number.add_theme_constant_override("shadow_offset_y", 5)
    countdown_layer.add_child(countdown_number)
    countdown_number.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    if not lan_session.is_host():
        back_button.z_index = 31

func _configure_lan_selection() -> void:
    local_player_id = lan_session.local_peer_id()
    var supported := []
    for i in range(CLASS_IDS.size()):
        if CLASS_IDS[i] in lan_session.CLASS_IDS:
            supported.append(i)
    selection_state.available_classes = supported
    _select(supported[0] if not supported.is_empty() else 0)
    lan_session.room_changed.connect(_apply_lan_snapshot)
    lan_session.request_rejected.connect(_lan_request_rejected)
    _apply_lan_snapshot(lan_session.snapshot)
    if not supported.is_empty():
        _publish_initial_hover.call_deferred()

func _publish_initial_hover() -> void:
    var player: Dictionary = selection_state.players.get(local_player_id, {})
    if lan_snapshot.get("phase") == "selecting" and int(player.get("preview", -1)) == -1:
        lan_session.set_hovered_class(CLASS_IDS[selected])

func _lan_request_rejected(message: String) -> void:
    if lan_snapshot.get("phase") == "selecting":
        _show_popup("notice", message)

func _apply_lan_snapshot(snapshot: Dictionary) -> void:
    lan_snapshot = snapshot
    var phase: String = snapshot.get("phase", "")
    var selecting := phase == "selecting"
    var counting_down := phase == "countdown"
    if not selecting:
        lan_pending_choice = -1
    for row in rows:
        row.disabled = not selecting
    details_button.disabled = not selecting or detail_grid.get_child_count() == 0
    back_button.visible = selecting or counting_down
    back_button.disabled = not selecting and (not counting_down or lan_session.is_host())
    if not selecting and popup_layer.visible:
        _dismiss_popup(false)
    if not selecting and not counting_down:
        for portrait in portraits:
            portrait.disabled = true
        ready_button.disabled = true
        _update_lan_clock()
        return
    var players: Dictionary = {}
    lan_by_seat.clear()
    player_ids.clear()
    for member: Dictionary in snapshot.get("players", []):
        var seat := int(member.seat) + 1
        var peer := int(member.peer_id)
        var hovered := int(member.preview)
        var locked := int(member.locked)
        lan_by_seat[seat] = peer
        player_ids.append(peer)
        players[peer] = {"preview": locked if locked != -1 else hovered, "locked": locked}
    selection_state.apply_lan_players(players, "selection" if selecting else "countdown")
    var local: Dictionary = players.get(local_player_id, {})
    if int(local.get("preview", -1)) == lan_pending_choice or int(local.get("locked", -1)) != -1:
        lan_pending_choice = -1
    ready_button.disabled = not selecting or local.is_empty() or selection_state.available_classes.is_empty()
    for i in range(portraits.size()):
        portraits[i].disabled = not selecting or i not in selection_state.available_classes or int(local.get("locked", -1)) != -1
    timer_plate.visible = selecting
    _refresh_selection()
    _update_lan_clock()

func _update_lan_clock() -> void:
    var phase := str(lan_snapshot.get("phase", ""))
    if phase == "selecting":
        countdown_layer.hide()
        var seconds := ceili(lan_session.seconds_remaining())
        var locked := 0
        for entry: Dictionary in selection_state.players.values():
            locked += int(entry.locked != -1)
        timer_label.text = "%d/%d Ready · %ds" % [locked, player_ids.size(), seconds]
    elif phase == "countdown" or (countdown_layer.visible and phase == "loading"):
        var remaining := minf(lan_session.seconds_remaining(), 5.0) if phase == "countdown" else 0.0
        var number := ceili(remaining)
        countdown_layer.show()
        countdown_number.text = str(number)
        var fraction := number - remaining
        var alpha := minf(smoothstep(0.0, 0.13, fraction), 1.0 - smoothstep(0.85, 1.0, fraction))
        countdown_number.modulate.a = 1.0 if number == 0 else lerpf(0.25, 1.0, alpha)
    else:
        countdown_layer.hide()

func _layout() -> void:
    var available := Rect2(Vector2.ZERO, size)
    if OS.has_feature("mobile"):
        var safe := DisplayServer.get_display_safe_area()
        var window_size := Vector2(DisplayServer.window_get_size())
        if safe.size.x > 0 and safe.size.y > 0 and window_size.x > 0 and window_size.y > 0:
            var offset := Vector2(safe.position - DisplayServer.window_get_position())
            var ratio := get_viewport().get_visible_rect().size / window_size
            var safe_rect := Rect2(offset * ratio, Vector2(safe.size) * ratio)
            available = available.intersection(safe_rect)
            if available.size.x <= 0 or available.size.y <= 0:
                available = Rect2(Vector2.ZERO, size)
    _apply_layout(available)

func _apply_layout(available: Rect2) -> void:
    var factor := minf(available.size.x / 1280.0, available.size.y / 720.0)
    if factor <= 0.0:
        return
    selection_bounds = available
    _layout_skill_popup(available)
    var width := maxf(1280.0, available.size.x / factor)
    var margin := clampf(width * 0.025, 24.0, 42.0)
    var usable := width - margin * 2.0 - 20.0
    var left_width := clampf(width * 0.255, 310.0, 400.0)
    var portrait_size := minf(145.0, (left_width - 54.0) / 3.0)
    var right_width := clampf(usable * 0.28, 415.0, 445.0)
    var middle_width := usable - left_width - right_width
    var middle_x := margin + left_width + 10.0
    var right_x := middle_x + middle_width + 10.0
    content.size = Vector2(width, 720)
    content.scale = Vector2.ONE * factor
    content.position = available.position + (available.size - Vector2(width, 720) * factor) * 0.5
    if is_instance_valid(countdown_number):
        countdown_number.add_theme_font_size_override("font_size", maxi(32, roundi(130 * factor)))
    for item in layout_items:
        var node: Control = item.node
        var original: Vector2 = item.position
        node.position = original
        node.size = item.size
        if node == left_column:
            node.position.x = margin
            node.size.x = left_width
        elif node == center_column:
            node.position.x = middle_x
            node.size.x = middle_width
        elif node == right_column:
            node.position.x = right_x
            node.size.x = right_width
        elif original.x >= 855.0:
            node.position.x = right_x + (original.x - 855.0) + (right_width - 415.0) / 2.0
        elif original.x >= 410.0:
            node.position.x = middle_x + original.x - 410.0
            if node == preview_stage or node == character_details or node == skins_panel:
                node.size.x = middle_width - 30.0
            elif node == class_label:
                node.size.x = middle_width - 40.0
            elif node == timer_plate:
                node.position.x = middle_x + (middle_width - node.size.x) / 2.0
            elif node == back_button or node == ready_button:
                node.size.x = (middle_width - 45.0) / 2.0
                if node == ready_button:
                    node.position.x = middle_x + 30.0 + node.size.x
            elif node is Label:
                node.size.x = middle_width - 75.0
    portrait_scroll.position = Vector2(margin + 10.0, 40.0)
    portrait_scroll.size = Vector2(left_width - 20.0, 3.0 * portrait_size + 20.0)
    for index in portraits.size():
        var portrait_button := portraits[index]
        portrait_button.custom_minimum_size = Vector2.ONE * portrait_size
        portrait_button.get_node("PortraitBorder").position = Vector2.ZERO
        portrait_button.get_node("PortraitBorder").size = portrait_button.custom_minimum_size
        for badge in badge_groups[index]:
            badge.size.x = portrait_size * 0.75
            badge.position.x = (portrait_size - badge.size.x) * 0.5
    forest.size = preview_stage.size - Vector2(4, 4)
    (forest.material as ShaderMaterial).set_shader_parameter("card_size", forest.size)
    preview.position.x = preview_stage.size.x / 2.0
    background.position = -content.position / factor
    background.size = size / factor
    vignette.position = background.position
    vignette.size = background.size

func _leather_style(path: String, area: Rect2i, dimensions: Vector2i, margins: Vector2) -> StyleBoxTexture:
    var image := (load(path) as Texture2D).get_image().get_region(area)
    image.resize(dimensions.x, dimensions.y, Image.INTERPOLATE_LANCZOS)
    var style := StyleBoxTexture.new()
    style.texture = ImageTexture.create_from_image(image)
    style.texture_margin_left = margins.x
    style.texture_margin_right = margins.x
    style.texture_margin_top = margins.y
    style.texture_margin_bottom = margins.y
    style.set_content_margin_all(0)
    return style

func _panel(rect: Rect2, color: Color) -> Panel:
    var panel := Panel.new()
    panel.position = rect.position
    panel.size = rect.size
    var style := StyleBoxFlat.new()
    style.bg_color = color
    style.border_color = Color("ae7945")
    style.set_border_width_all(2)
    style.set_corner_radius_all(4)
    var panel_style: StyleBox = style
    if color == Color("2b1918"):
        panel_style = leather_panel
    panel.add_theme_stylebox_override("panel", panel_style)
    content.add_child(panel)
    return panel

func _add_panel_frame(panel: Panel) -> void:
    var fill := panel.get_theme_stylebox("panel") as StyleBoxFlat
    fill.set_border_width_all(0)
    fill.set_corner_radius_all(int(PANEL_FRAME_STEPS.y))
    var frame := Panel.new()
    frame.name = "BronzeFrame"
    frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
    frame.add_theme_stylebox_override("panel", panel_frame_skin)
    panel.add_child(frame)
    frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _label(rect: Rect2, value: String, font_size: int, align := HORIZONTAL_ALIGNMENT_LEFT, parent: Control = null) -> Label:
    var label := Label.new()
    label.position = rect.position
    label.size = rect.size
    label.text = value
    label.horizontal_alignment = align
    label.add_theme_font_size_override("font_size", font_size)
    label.add_theme_color_override("font_color", Color("f4d5a0"))
    (parent if parent != null else content).add_child(label)
    return label

func _button(rect: Rect2, title: String, parent: Control = null, use_leather := true) -> Button:
    var button := Button.new()
    preload("res://scripts/ui/ui_sound.gd").bind_button(button)
    button.position = rect.position
    button.size = rect.size
    button.text = title
    button.add_theme_font_size_override("font_size", 20)
    for state in ["normal", "hover", "pressed", "disabled", "focus"]:
        var style := StyleBoxFlat.new()
        style.bg_color = Color("291718") if state != "hover" else Color("55302a")
        style.border_color = Color("d69952") if state in ["hover", "focus"] else Color("926139")
        style.set_border_width_all(2 if use_leather or state == "focus" else 1)
        style.set_corner_radius_all(4)
        if state == "focus":
            style.draw_center = false
        if use_leather and not title.is_empty() and state in ["normal", "hover", "pressed"]:
            var leather := leather_button.duplicate() as StyleBoxTexture
            leather.modulate_color = Color(1.18, 1.18, 1.18) if state == "hover" else (Color(0.75, 0.75, 0.75) if state == "pressed" else Color.WHITE)
            button.add_theme_stylebox_override(state, leather)
        else:
            button.add_theme_stylebox_override(state, style)
    (content if parent == null else parent).add_child(button)
    return button

func _select(index: int) -> void:
    selected = index
    var background_path := "res://assets/ui/character_selection/%s_homeland.png" % CLASS_IDS[index]
    forest.texture = load(background_path) as Texture2D
    preview.sprite_frames = previews[index]
    preview.play("idle")
    class_label.text = NAMES[index]
    skin_portrait.texture = portraits[index].get_node("Portrait").texture
    var skin_button := skin_portrait.get_parent() as Button
    skin_button.tooltip_text = "%s · Default skin" % NAMES[index]
    skin_button.accessibility_name = skin_button.tooltip_text
    var stats := [
        BASE_STATS.HEALTH[index], BASE_STATS.MOVE_SPEED,
        BASE_STATS.MAGIC_DAMAGE[index], BASE_STATS.PHYSICAL_DAMAGE[index], BASE_STATS.armor(index),
    ]
    for stat in range(attribute_values.size()):
        var value := attribute_values[stat]
        value.text = ("%.2f" % stats[stat]).rstrip("0").rstrip(".")
        var stat_name: String = ATTRIBUTE_NAMES[stat]
        var tooltip := stat_name
        value.accessibility_name = "%s: %s" % [stat_name, value.text]
        if CLASS_IDS[index] == &"archer" and stat == 3:
            var minimum := BASE_STATS.ARCHER_ARROW_DAMAGE * BASE_STATS.ARCHER_MIN_DRAW_MULTIPLIER
            tooltip = "%s (%d–%d per arrow, %d at full charge)" % [stat_name, minimum, stats[stat], stats[stat]]
            value.accessibility_name = tooltip
        value.get_parent().tooltip_text = tooltip
    lore_text.text = LORE[index]
    for i in range(portraits.size()):
        portraits[i].modulate = Color.WHITE if i == index else Color(0.75, 0.75, 0.75)
    var skills = CATALOG.skill_manifest(CLASS_IDS[index])
    var icons: Dictionary = skills.get("icons", {}) if skills is Dictionary else {}
    for i in range(rows.size()):
        var path := CATALOG.icon_path(index, i, icons)
        rows[i].get_node("Icon").texture = load(path) as Texture2D if not path.is_empty() else null
    _inspect(0)

func _inspect(index: int) -> void:
    if popup_kind == "skill_details":
        _dismiss_popup()
    inspected = index
    var skill_name: String = LOADOUTS[selected][index]
    detail_name.text = skill_name
    var card := SKILL_DETAILS.for_slot(CLASS_IDS[selected], index)
    for container in [detail_categories, detail_grid]:
        for child in container.get_children():
            container.remove_child(child)
            child.queue_free()
    detail_description.text = ""
    details_button.disabled = card.is_empty() or rows[index].disabled
    if not card.is_empty():
        for category in card[0]:
            detail_categories.add_child(_skill_category(category))
        detail_description.text = card[1]
        for reading in card[2]:
            detail_grid.add_child(_skill_reading(reading))
    detail_grid.columns = 3
    var usable_width := detail_scroll.size.x - detail_scroll.get_v_scroll_bar().get_combined_minimum_size().x
    if detail_grid.get_combined_minimum_size().x > usable_width:
        detail_grid.columns = 2
    var dense_readings := detail_grid.get_child_count() > detail_grid.columns * 3
    detail_grid.add_theme_constant_override("v_separation", 2 if dense_readings else 5)
    if dense_readings:
        for reading: Control in detail_grid.get_children():
            reading.custom_minimum_size.y = 25
    _layout_skill_header()
    detail_scroll.scroll_vertical = 0
    detail_icon.texture = rows[index].get_node("Icon").texture
    for i in range(rows.size()):
        rows[i].modulate = Color.WHITE if i == index else Color(0.78, 0.78, 0.78)
