extends Control

signal map_selected(map_id: String, difficulty_tier: int)
signal selection_cancelled
@export var local_flow_preview := false
@export var show_test_access := false

const DESIGN := Vector2(1280, 720)
const DETAILS_MAX_SIZE := Vector2(1584, 864)
const BIOME_AREA := Rect2(80, 104, 1120, 520)
const BIOME_GAP := 16
const SCROLLBAR_WIDTH := 24
const SCROLLBAR_GAP := 12
const STAGE_CARD := Rect2(32, 108, 512, 370)
const STAGE_GAP := 32
const SCROLL_EDGE := 18
const WHEEL_STEP := 96.0
const BIOME_COUNT := 3
const GOLD := Color("ffe1aa")
const BIOMES = preload("res://scripts/biome_catalog.gd")
const ART := "res://assets/ui/map_selection/"
const DETAILS_ART := ART + "details/"
const DIRECTION_TRIANGLE := preload("res://assets/ui/map_selection/RENDERED_MAP_DIRECTION_TRIANGLE_V1.png")
const DIFFICULTY_WIDTH := 460.0
const DIFFICULTY_THUMB_SIZE := 28
const DIFFICULTY_TRAVEL := DIFFICULTY_WIDTH - DIFFICULTY_THUMB_SIZE
const DIFFICULTY_SNAP_SECONDS := 0.18
const DIFFICULTY_RAIL_ART := preload("res://assets/ui/map_selection/details/RENDERED_MAP_DIFFICULTY_RAIL_V1.png")
const DIFFICULTY_THUMB_ART := preload("res://assets/ui/map_selection/details/RENDERED_MAP_DIFFICULTY_THUMB_V1.png")
const DETAIL_SHEET_SIZE := Vector2(830, 594)
const STAT_ICON = preload("res://scripts/ui/combat_stat_icon.gd")
const CLOSE_BUTTON_ART := "res://assets/ui/menu/Main Menu/Controls/GENERATE_MENU_CLOSE_BUTTON_V1.png"
const PROGRESS = preload("res://scripts/solo_stage_progress.gd")
var biome_descriptors := BIOMES.ENTRIES
var progress_path := PROGRESS.PATH
var forest_cleared := false
var page := ""
var canvas: Control
var content: Control
var button_skin: StyleBoxTexture
var back_skin: StyleBoxTexture
var back_arrow: Texture2D
var biome_down: Texture2D
var biome_up: Texture2D
var scrollbar_rail: StyleBoxTexture
var scrollbar_thumb: StyleBoxTexture
var selector_art: AtlasTexture
var background: TextureRect
var details_notice: Label
var details_section_skin: StyleBoxTexture
var details_skin: StyleBoxTexture
var details_card: Panel
var details_id := ""
var details_biome: Dictionary = {}
var details_entry_scene := ""
var details_boss: Button
var difficulty_slider: HSlider
var difficulty_tier := 0
var highest_unlocked_tier := 0
var has_scenarios := false
var difficulty_buttons: Array[Button] = []
var difficulty_tween: Tween
var difficulty_rail: StyleBoxTexture
var difficulty_selected_style: StyleBoxFlat
var detail_overlay: Control
var detail_sheet: Panel
var detail_close_skin: StyleBoxTexture
var detail_opener: Button
var details_focus_modes := {}
var portrait_textures := {}
var card_border: StyleBoxTexture
var biome_scroll: ScrollContainer
var wheel_tween: Tween
var wheel_target := 0.0
var lan_session: Node
var lan_snapshot: Dictionary = {}
var lan_notice: Label

func configure_lan(session: Node) -> void:
    lan_session = session

func apply_lan_snapshot(snapshot: Dictionary) -> void:
    var host_cleared := bool(snapshot.get("forest_cleared", snapshot.get("eligible", false)))
    var cleared_changed := forest_cleared != host_cleared
    var scenarios_changed := int(lan_snapshot.get("max_tier", 0)) != int(snapshot.get("max_tier", 0))
    lan_snapshot = snapshot
    forest_cleared = host_cleared
    if snapshot.get("phase") == "map_details":
        var biome := BIOMES.get_entry(snapshot.get("map_id", BIOMES.DEFAULT_ID), biome_descriptors)
        if biome.is_empty():
            return
        if page != "details" or details_id != biome.id or scenarios_changed:
            show_details(biome)
        if is_instance_valid(difficulty_slider):
            var tier := clampi(int(snapshot.get("scenario", 0)), 0, highest_unlocked_tier)
            if tier != difficulty_tier:
                if is_instance_valid(detail_overlay) and detail_overlay.name != &"ScenarioDetailsOverlay":
                    _close_detail_popup()
                _highlight_difficulty(tier)
            difficulty_slider.value = tier
    elif page != "selection" or cleared_changed:
        show_selection()
    if is_instance_valid(lan_notice):
        lan_notice.text = str(snapshot.get("notice", ""))

func _lan_host() -> bool:
    return lan_session != null and lan_session.is_host()

func _show_lan_request_error(message: String) -> void:
    if is_instance_valid(lan_notice):
        lan_notice.text = message

func _ready() -> void:
    forest_cleared = not local_flow_preview and BIOMES.get_entry(BIOMES.DEFAULT_ID).progress.is_cleared(progress_path)
    texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    selector_art = AtlasTexture.new()
    selector_art.atlas = load(ART + "GENERATE_MAP_SELECTION_SHELL_V1.png")
    selector_art.region = Rect2(13, 13, 1809, 831)
    var button_art := "res://assets/ui/shared/leather_button.png"
    var button_region := Rect2i(133, 142, 1907, 436)
    button_skin = _skin(button_art, button_region, Vector2i(381, 87), Vector2(19, 16))
    back_skin = _skin(button_art, button_region, Vector2i(254, 58), Vector2(13, 11))
    card_border = _skin(ART + "Card Border Source.png", Rect2i(86, 109, 1091, 1044), Vector2i(182, 174), Vector2(17, 16))
    card_border.draw_center = false
    card_border.modulate_color = Color(0.82, 0.73, 0.63)
    var triangle := DIRECTION_TRIANGLE.get_image()
    var return_arrow := triangle.duplicate() as Image
    return_arrow.flip_x()
    back_arrow = ImageTexture.create_from_image(return_arrow)
    var scroll_indicator := triangle.duplicate() as Image
    scroll_indicator.rotate_90(CLOCKWISE)
    biome_down = ImageTexture.create_from_image(scroll_indicator)
    var up_indicator := scroll_indicator.duplicate() as Image
    up_indicator.rotate_180()
    biome_up = ImageTexture.create_from_image(up_indicator)
    scrollbar_rail = _skin(ART + "GENERATE_MAP_SCROLLBAR_RAIL_V1.png", Rect2i(401, 87, 85, 1600), Vector2i(SCROLLBAR_WIDTH, 320), Vector2(10, 10))
    scrollbar_thumb = _skin(ART + "GENERATE_MAP_SCROLLBAR_THUMB_V1.png", Rect2i(222, 133, 280, 1950), Vector2i(SCROLLBAR_WIDTH, 196), Vector2(10, 8))
    scrollbar_rail.set_content_margin_all(0)
    scrollbar_thumb.set_content_margin_all(0)
    canvas = Control.new()
    canvas.size = DESIGN
    add_child(canvas)
    background = TextureRect.new()
    background.texture = load("res://assets/ui/character_selection/menu_forest_base.png")
    background.size = DESIGN
    background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
    background.modulate = Color(0.46, 0.46, 0.46)
    background.mouse_filter = Control.MOUSE_FILTER_IGNORE
    canvas.add_child(background)
    content = Control.new()
    content.size = DESIGN
    canvas.add_child(content)
    get_viewport().size_changed.connect(_layout)
    if lan_session != null:
        lan_session.request_rejected.connect(_show_lan_request_error)
        apply_lan_snapshot(lan_session.snapshot)
    else:
        show_selection()

func _layout() -> void:
    var view := get_viewport_rect().size
    var safe := Rect2(Vector2.ZERO, view)
    if OS.has_feature("mobile"):
        var reported := DisplayServer.get_display_safe_area()
        var window_size := Vector2(DisplayServer.window_get_size())
        if reported.size.x > 0 and reported.size.y > 0 and window_size.x > 0 and window_size.y > 0:
            var offset := Vector2(reported.position - DisplayServer.window_get_position())
            var ratio := view / window_size
            var candidate := safe.intersection(Rect2(offset * ratio, Vector2(reported.size) * ratio))
            if candidate.size.x > 0 and candidate.size.y > 0:
                safe = candidate
    _apply_layout(safe, view)

func _apply_layout(safe: Rect2, view: Vector2) -> void:
    var factor := minf(safe.size.x / DESIGN.x, safe.size.y / DESIGN.y)
    if factor <= 0.0:
        return
    canvas.scale = Vector2.ONE * factor
    canvas.position = Vector2.ZERO
    canvas.size = view / factor
    background.size = canvas.size
    var available := safe.size / factor
    content.size = available.clamp(DESIGN, DETAILS_MAX_SIZE) if page == "details" else DESIGN
    content.position = safe.position / factor + (available - content.size) * 0.5
    if is_instance_valid(detail_sheet):
        detail_sheet.position = content.get_rect().get_center() - DETAIL_SHEET_SIZE * 0.5

func _skin(path: String, region: Rect2i, dimensions: Vector2i, margins: Vector2) -> StyleBoxTexture:
    var image := (load(path) as Texture2D).get_image().get_region(region)
    image.resize(dimensions.x, dimensions.y, Image.INTERPOLATE_LANCZOS)
    var style := StyleBoxTexture.new()
    style.texture = ImageTexture.create_from_image(image)
    style.texture_margin_left = margins.x
    style.texture_margin_right = margins.x
    style.texture_margin_top = margins.y
    style.texture_margin_bottom = margins.y
    return style

func _panel(parent: Control, rect: Rect2, skin: StyleBox) -> Panel:
    var node := Panel.new()
    node.position = rect.position
    node.size = rect.size
    node.add_theme_stylebox_override("panel", skin)
    parent.add_child(node)
    return node

func _label(parent: Control, value: String, rect: Rect2, font_size := 24, alignment := HORIZONTAL_ALIGNMENT_CENTER) -> Label:
    var label := Label.new()
    label.text = value
    label.position = rect.position
    label.size = rect.size
    label.horizontal_alignment = alignment
    label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    label.add_theme_font_size_override("font_size", font_size)
    label.add_theme_color_override("font_color", GOLD)
    label.mouse_filter = Control.MOUSE_FILTER_IGNORE
    parent.add_child(label)
    return label

func _button(parent: Control, title: String, rect: Rect2, callback: Callable, skin: StyleBoxTexture = null) -> Button:
    var button := Button.new()
    preload("res://scripts/ui/ui_sound.gd").bind_button(button)
    if not title.is_empty():
        button.name = title.replace(" ", "")
    button.text = title
    button.position = rect.position
    button.size = rect.size
    button.add_theme_font_size_override("font_size", 21)
    button.add_theme_color_override("font_color", GOLD)
    for state in ["normal", "hover", "pressed", "disabled"]:
        var style := (skin if skin != null else button_skin).duplicate() as StyleBoxTexture
        style.modulate_color = Color(1.15, 1.15, 1.15) if state == "hover" else (Color(0.55, 0.55, 0.55) if state == "disabled" else Color.WHITE)
        button.add_theme_stylebox_override(state, style)
    button.pressed.connect(callback)
    parent.add_child(button)
    return button

func _back_button(parent: Control, rect: Rect2, callback: Callable, guest: bool) -> Button:
    var button := _button(parent, "Leave Party" if guest else "Back", rect, callback, back_skin)
    if not guest:
        button.icon = back_arrow
        button.alignment = HORIZONTAL_ALIGNMENT_LEFT
        button.add_theme_constant_override("h_separation", 9)
    var tones := {"normal": 0.83, "hover": 1.04, "pressed": 0.67, "disabled": 0.55}
    for state in tones:
        var style := button.get_theme_stylebox(state) as StyleBoxTexture
        var tone: float = tones[state]
        style.modulate_color = Color(tone, tone, tone)
        style.content_margin_top = 6
        style.content_margin_bottom = 6
        if not guest:
            style.content_margin_left = 31
    for state in ["font_hover_color", "font_pressed_color", "font_focus_color"]:
        button.add_theme_color_override(state, GOLD)
    button.add_theme_stylebox_override("focus", _rounded_style(Color.TRANSPARENT, Color("e1bc85"), 6, 1))
    button.size = rect.size
    return button

func _clear() -> void:
    _close_detail_popup()
    _stop_difficulty_tween()
    difficulty_slider = null
    difficulty_buttons.clear()
    difficulty_tier = 0
    details_card = null
    details_boss = null
    details_biome = {}
    details_id = ""
    details_entry_scene = ""
    _stop_wheel_scroll()
    biome_scroll = null
    details_notice = null
    lan_notice = null
    for child in content.get_children():
        content.remove_child(child)
        child.queue_free()

func _art(parent: Control, path: String, region: Rect2, rect: Rect2) -> TextureRect:
    var atlas := AtlasTexture.new()
    atlas.atlas = load(path)
    atlas.region = region
    return _image(parent, atlas, rect)

func _image(parent: Control, texture: Texture2D, rect: Rect2, stretch_mode := TextureRect.STRETCH_KEEP_ASPECT_CENTERED) -> TextureRect:
    var image := TextureRect.new()
    image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    image.texture = texture
    image.position = rect.position
    image.size = rect.size
    image.stretch_mode = stretch_mode
    image.mouse_filter = Control.MOUSE_FILTER_IGNORE
    parent.add_child(image)
    return image

func show_selection() -> void:
    var return_id := details_id if page == "details" else ""
    page = "selection"
    _clear()
    _label(content, "Map Selection (test access)" if show_test_access else "Map Selection", Rect2(350, 18, 580, 70), 34 if show_test_access else 38)
    var guest := lan_session != null and not _lan_host()
    var back := _back_button(content, Rect2(BIOME_AREA.position.x, 28, 172 if guest else 144, 52), _cancel_selection, guest)
    if lan_session != null:
        lan_notice = _label(content, "", Rect2(280, 654, 720, 36), 19)

    var scroll := ScrollContainer.new()
    biome_scroll = scroll
    scroll.name = "BiomeScroll"
    scroll.position = BIOME_AREA.position
    scroll.size = BIOME_AREA.size + Vector2(SCROLLBAR_WIDTH + SCROLLBAR_GAP, 0)
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED if guest else ScrollContainer.SCROLL_MODE_AUTO
    if guest:
        scroll.mouse_filter = Control.MOUSE_FILTER_IGNORE
    scroll.add_theme_constant_override("scrollbar_h_separation", SCROLLBAR_GAP)
    scroll.scroll_deadzone = 8
    scroll.scroll_vertical_custom_step = 48
    scroll.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
    _set_scroll_edge_fade(scroll)
    var scrollbar := scroll.get_v_scroll_bar()
    _style_map_scrollbar(scrollbar, "Biome scroll position")
    if guest:
        scrollbar.focus_mode = Control.FOCUS_NONE
        scrollbar.mouse_filter = Control.MOUSE_FILTER_IGNORE
    content.add_child(scroll)

    var sections := VBoxContainer.new()
    sections.add_theme_constant_override("separation", BIOME_GAP)
    scroll.add_child(sections)
    var stage_buttons: Array[Button] = []
    var return_index := -1
    for biome: Dictionary in biome_descriptors.values():
        var section := _biome_panel(sections, biome.section_title, biome.section_name)
        var stage_button := _stage_preview(section, biome)
        if biome.id == return_id:
            return_index = stage_buttons.size()
        stage_buttons.append(stage_button)
        if guest or (lan_session != null and not biome.lan_enabled):
            stage_button.disabled = true
            stage_button.add_theme_stylebox_override("disabled", StyleBoxEmpty.new())
            stage_button.focus_mode = Control.FOCUS_NONE
    for index in range(stage_buttons.size() + 1, BIOME_COUNT + 1):
        _future_stages(_biome_panel(sections, "Biome %d" % index, "Biome%d" % index), index)
    if guest:
        _layout()
        back.grab_focus()
        return

    var up := _image(content, biome_up, Rect2(628, 79, 24, 20))
    var down := _image(content, biome_down, Rect2(628, 641, 24, 20))
    up.name = "PreviousBiomeIndicator"
    down.name = "NextBiomeIndicator"
    up.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
    down.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR

    for stage_button in stage_buttons:
        stage_button.focus_previous = stage_button.get_path_to(back)
        stage_button.focus_neighbor_left = stage_button.focus_previous
        stage_button.focus_neighbor_top = stage_button.focus_previous
        stage_button.focus_next = stage_button.get_path_to(scrollbar)
        stage_button.focus_neighbor_bottom = stage_button.focus_next
    scrollbar.focus_next = scrollbar.get_path_to(back)
    back.focus_previous = back.get_path_to(scrollbar)
    var update_navigation := func():
        var position := scrollbar.value
        var remaining := scrollbar.max_value - scrollbar.page - position
        _update_scroll_indicator(up, position)
        _update_scroll_indicator(down, remaining)
        var focus_card: Button
        for index in stage_buttons.size():
            var card := stage_buttons[index]
            var top := STAGE_CARD.position.y + index * (BIOME_AREA.size.y + BIOME_GAP) - position
            var card_can_focus := not card.disabled and top >= SCROLL_EDGE and top + STAGE_CARD.size.y <= BIOME_AREA.size.y - SCROLL_EDGE
            var had_focus := card.has_focus()
            card.focus_mode = Control.FOCUS_ALL if card_can_focus else Control.FOCUS_NONE
            if card_can_focus and focus_card == null:
                focus_card = card
            elif had_focus and not card_can_focus:
                scrollbar.grab_focus()
        back.focus_next = back.get_path_to(focus_card if focus_card != null else scrollbar)
        back.focus_neighbor_right = back.focus_next
        back.focus_neighbor_bottom = back.focus_next
        scrollbar.focus_previous = scrollbar.get_path_to(focus_card if focus_card != null else back)
    scrollbar.value_changed.connect(func(_value: float): update_navigation.call())
    scrollbar.changed.connect(update_navigation)
    scroll.scroll_started.connect(_stop_wheel_scroll)
    update_navigation.call()
    _layout()
    if return_index >= 0:
        if return_index == 0:
            stage_buttons[0].grab_focus()
        else:
            _restore_stage_focus.call_deferred(scroll, stage_buttons[return_index], return_index)

func _restore_stage_focus(scroll: ScrollContainer, button: Button, index: int) -> void:
    if not is_instance_valid(scroll) or not scroll.is_inside_tree():
        return
    scroll.scroll_vertical = roundi(index * (BIOME_AREA.size.y + BIOME_GAP))
    button.grab_focus()

func _update_scroll_indicator(indicator: TextureRect, distance: float) -> void:
    indicator.visible = distance > 0.5
    indicator.modulate.a = smoothstep(0.0, 40.0, distance) * 0.85

func _set_scroll_edge_fade(scroll: ScrollContainer) -> void:
    var gradient := Gradient.new()
    gradient.colors = PackedColorArray([Color(0.035, 0.027, 0.023, 0.84), Color(0.035, 0.027, 0.023, 0.0)])
    var fade := GradientTexture2D.new()
    fade.gradient = gradient
    fade.width = 2
    fade.height = SCROLL_EDGE
    fade.fill_to = Vector2(0, 1)
    scroll.scroll_hint_mode = ScrollContainer.SCROLL_HINT_MODE_ALL
    scroll.add_theme_icon_override("scroll_hint_vertical", fade)
    scroll.add_theme_color_override("scroll_hint_vertical_color", Color.WHITE)

func _input(event: InputEvent) -> void:
    if is_instance_valid(detail_overlay) and event.is_action_pressed("ui_cancel"):
        get_viewport().set_input_as_handled()
        _close_detail_popup()
        return
    if is_instance_valid(difficulty_slider) and difficulty_slider.focus_mode != Control.FOCUS_NONE:
        var pointer_press: bool = event is InputEventScreenTouch and event.pressed
        pointer_press = pointer_press or (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT)
        if pointer_press and _locked_difficulty_rail_press(event.position):
            get_viewport().set_input_as_handled()
            return
        var step := 0
        if difficulty_slider.has_focus():
            step = int(event.is_action_pressed("ui_right", true)) - int(event.is_action_pressed("ui_left", true))
        if event is InputEventMouseButton and event.pressed and difficulty_slider.get_global_rect().has_point(event.position):
            step = int(event.button_index == MOUSE_BUTTON_WHEEL_UP) - int(event.button_index == MOUSE_BUTTON_WHEEL_DOWN)
        if step != 0:
            get_viewport().set_input_as_handled()
            _snap_difficulty(difficulty_tier + step)
            return
    if not is_instance_valid(biome_scroll) or not biome_scroll.is_visible_in_tree():
        return
    if lan_session != null and not _lan_host():
        return
    if event is InputEventScreenTouch or event is InputEventPanGesture:
        _stop_wheel_scroll()
    if not event is InputEventMouseButton or not event.pressed or not biome_scroll.get_global_rect().has_point(event.position):
        return
    if event.button_index == MOUSE_BUTTON_LEFT:
        _stop_wheel_scroll()
        return
    if event.shift_pressed or event.button_index not in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
        return
    get_viewport().set_input_as_handled()
    var bar := biome_scroll.get_v_scroll_bar()
    var from := wheel_target if wheel_tween != null and wheel_tween.is_running() else bar.value
    var direction := 1.0 if event.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1.0
    var factor: float = event.factor if event.factor > 0.0 else 1.0
    wheel_target = clampf(from + direction * WHEEL_STEP * factor, 0.0, bar.max_value - bar.page)
    _stop_wheel_scroll()
    wheel_tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
    wheel_tween.tween_property(bar, "value", wheel_target, 0.18)

func _stop_wheel_scroll() -> void:
    if wheel_tween != null:
        wheel_tween.kill()
        wheel_tween = null

func _style_map_scrollbar(scrollbar: VScrollBar, accessible_name: String) -> void:
    scrollbar.custom_minimum_size.x = SCROLLBAR_WIDTH
    scrollbar.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
    scrollbar.focus_mode = Control.FOCUS_ALL
    scrollbar.accessibility_name = accessible_name
    scrollbar.add_theme_stylebox_override("scroll", scrollbar_rail)
    scrollbar.add_theme_stylebox_override("grabber", scrollbar_thumb)
    var focused := scrollbar_rail.duplicate() as StyleBoxTexture
    focused.modulate_color = Color(1.23, 1.23, 1.23)
    scrollbar.add_theme_stylebox_override("scroll_focus", focused)
    var highlighted := scrollbar_thumb.duplicate() as StyleBoxTexture
    highlighted.modulate_color = Color(1.17, 1.17, 1.17)
    scrollbar.add_theme_stylebox_override("grabber_highlight", highlighted)
    var pressed := scrollbar_thumb.duplicate() as StyleBoxTexture
    pressed.modulate_color = Color(1.28, 1.28, 1.28)
    scrollbar.add_theme_stylebox_override("grabber_pressed", pressed)

func _biome_panel(parent: VBoxContainer, title: String, node_name: String) -> Control:
    var panel := Control.new()
    panel.name = node_name
    panel.custom_minimum_size = BIOME_AREA.size
    panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
    parent.add_child(panel)
    _image(panel, selector_art, Rect2(Vector2.ZERO, BIOME_AREA.size))
    _label(panel, title, Rect2(32, 24, 1056, 50), 32, HORIZONTAL_ALIGNMENT_LEFT)
    _fill(panel, Rect2(32, 84, 1056, 2), Color("855334aa"))
    return panel

func _stage_preview(selector: Control, biome: Dictionary) -> Button:
    var card := _stage_card(selector, 0, biome.card_name + "Card")
    var width := STAGE_CARD.size.x
    var height := STAGE_CARD.size.y
    var preview := _image(card, load(biome.preview), Rect2(5, 5, width - 10, height - 10), TextureRect.STRETCH_KEEP_ASPECT_COVERED)
    preview.name = "StagePreview"
    preview.show_behind_parent = true
    var title := _label(card, biome.title, Rect2(22, height - 69, width - 44, 50), 32, HORIZONTAL_ALIGNMENT_LEFT)
    title.name = "StageTitle"
    title.add_theme_color_override("font_shadow_color", Color("100a06"))
    title.add_theme_constant_override("shadow_offset_y", 2)
    var cleared: bool = forest_cleared if biome.id == BIOMES.DEFAULT_ID else (lan_session == null and biome.progress.is_cleared(progress_path))
    if cleared:
        _fill(card, Rect2(width - 122, 18, 106, 36), Color("222513"))
        _label(card, "Cleared", Rect2(width - 122, 18, 106, 36), 18).name = "ClearedBadge"

    var stage_button := _button(card, "", Rect2(Vector2.ZERO, STAGE_CARD.size), _open_biome.bind(biome))
    stage_button.name = biome.card_name
    stage_button.accessibility_name = biome.title
    stage_button.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
    for state in ["hover", "pressed", "focus"]:
        var border := card_border.duplicate() as StyleBoxTexture
        border.modulate_color = Color("9e744c") if state == "pressed" else Color.WHITE
        stage_button.add_theme_stylebox_override(state, border)
    stage_button.add_theme_stylebox_override("hover_pressed", stage_button.get_theme_stylebox("pressed"))
    _planned_stage(selector, 1, 2, "Planned")
    var route := _image(selector, DIRECTION_TRIANGLE, Rect2(STAGE_CARD.end.x + 4, STAGE_CARD.get_center().y - 12, 24, 24))
    route.name = "ProgressionArrow"
    return stage_button

func _open_biome(biome: Dictionary) -> void:
    if lan_session == null:
        show_details(biome)
    elif _lan_host() and biome.lan_enabled:
        lan_session.request_open_map(StringName(biome.id))

func _future_stages(section: Control, biome: int) -> void:
    for slot in range(2):
        var status := "In progress" if biome == 2 and slot == 0 else "Planned"
        _planned_stage(section, slot, (biome - 1) * 2 + slot + 1, status)

func _planned_stage(parent: Control, slot: int, number: int, status: String) -> void:
    var card := _stage_card(parent, slot, "Stage%dCard" % number)
    _lock(card, Rect2(236, 77, 40, 48))
    _label(card, "Stage %d" % number, Rect2(26, 154, 460, 54), 31).name = "StageTitle"
    var status_label := _label(card, status, Rect2(26, 218, 460, 42), 23)
    status_label.name = "StageStatus"
    status_label.modulate = Color("c9b39e")

func _stage_card(parent: Control, slot: int, node_name: String) -> Panel:
    var rect := STAGE_CARD
    rect.position.x += slot * (STAGE_CARD.size.x + STAGE_GAP)
    var card := _framed_panel(parent, rect)
    card.name = node_name
    return card

func _framed_panel(parent: Control, rect: Rect2) -> Panel:
    var panel := _panel(parent, rect, card_border)
    panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
    # Inset the fill behind the brass so the stepped corners stay open.
    _fill(panel, Rect2(Vector2.ONE * 5, rect.size - Vector2.ONE * 10), Color("24160d")).show_behind_parent = true
    return panel

func _lock(parent: Control, rect: Rect2) -> void:
    _art(parent, ART + "Locked Marker Source.png", Rect2(302, 165, 698, 831), rect).name = "LockedMarker"

func show_details(biome: Dictionary = {}) -> void:
    page = "details"
    _clear()
    _layout()
    details_biome = BIOMES.get_entry(BIOMES.DEFAULT_ID, biome_descriptors) if biome.is_empty() else biome
    var stage := BIOMES.describe(details_biome)
    has_scenarios = details_biome.has("scenarios") and details_biome.has("details")
    highest_unlocked_tier = 0
    if has_scenarios:
        var maximum: int = details_biome.scenarios.TIER_NAMES.size() - 1
        var unlocked: int = details_biome.progress.highest_unlocked_tier(progress_path)
        if lan_session != null:
            unlocked = int(lan_snapshot.get("max_tier", 0))
        highest_unlocked_tier = clampi(unlocked, 0, maximum)
    details_id = stage.id
    details_entry_scene = stage.entry_scene
    if details_skin == null:
        details_skin = _skin(DETAILS_ART + "GENERATE_MAP_DETAILS_CARD_V1.png", Rect2i(16, 16, 1699, 876), Vector2i(850, 438), Vector2(42, 42))
        details_section_skin = _skin(DETAILS_ART + "GENERATE_MAP_DETAILS_SECTION_FRAME_V1.png", Rect2i(58, 43, 1187, 1120), Vector2i(342, 316), Vector2(18, 18))

    details_card = _panel(content, Rect2(), details_skin)
    details_card.name = "MapDetailsCard"
    details_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var card := details_card
    _place(card, Vector4(0, 0, 1, 1), Vector4(12, 12, -12, -12))
    var stage_title := _label(card, stage.title, Rect2(), 43, HORIZONTAL_ALIGNMENT_LEFT)
    _limit_header_text(stage_title)
    _place(stage_title, Vector4(0, 0, 1, 0), Vector4(24, 12, -232, 67))
    var description := _label(card, stage.description, Rect2(), 21, HORIZONTAL_ALIGNMENT_LEFT)
    description.name = "StageDescription"
    _limit_header_text(description)
    _place(description, Vector4(0, 0, 1, 0), Vector4(26, 65, -232, 100))
    var wave_count: int = stage.wave_count
    var wave_label := _label(card, "%d %s" % [wave_count, "wave" if wave_count == 1 else "waves"], Rect2(), 28)
    wave_label.name = "WaveCount"
    _place(wave_label, Vector4(1, 0, 1, 0), Vector4(-200, 27, -26, 78))
    _place(_fill(card, Rect2(), Color("855334cc")), Vector4(0, 0, 1, 0), Vector4(24, 109, -24, 111))

    var sections: Array[Panel] = []
    var titles := ["Map Preview", "Monsters", "Boss"]
    for i in range(titles.size()):
        var section := _panel(card, Rect2(), details_section_skin)
        section.name = titles[i].replace(" ", "")
        # Each third of the shell has the same effective inner width.
        _place(section, Vector4(i / 3.0, 0, (i + 1) / 3.0, 1), Vector4(24 - i * 12, 122, -i * 12, -133))
        var title := _label(section, titles[i], Rect2(), 25, HORIZONTAL_ALIGNMENT_LEFT)
        _place(title, Vector4(0, 0, 1, 0), Vector4(18, 7, -18, 46))
        _place(_fill(section, Rect2(), Color("855334cc")), Vector4(0, 0, 1, 0), Vector4(9, 47, -9, 49))
        sections.append(section)

    var picture := _image(sections[0], load(stage.preview), Rect2(), TextureRect.STRETCH_KEEP_ASPECT_COVERED)
    picture.name = "ScenarioPreview"
    picture.self_modulate = stage.get("preview_tint", Color.WHITE)
    _place(picture, Vector4(0, 0, 1, 1), Vector4(8, 49, -8, -8))
    _section_backdrop(sections[1], "MONSTER")
    _section_backdrop(sections[2], "BOSS")
    _monster_grid(sections[1], stage.monsters)
    details_boss = _portrait_button(sections[2], stage.boss, Vector2(246, 264), 216)
    _place(details_boss, Vector4(0.5, 0.5, 0.5, 0.5), Vector4(-123, -108, 123, 156))

    _place(_fill(card, Rect2(), Color("855334cc")), Vector4(0, 1, 1, 1), Vector4(24, -122, -24, -120))
    var guest := lan_session != null and not _lan_host()
    var back := _back_button(card, Rect2(), _back_from_details, guest)
    _place(back, Vector4(0, 1, 0, 1), Vector4(24, -77, 196 if guest else 168, -25))
    var select := _button(card, "Select", Rect2(), _select_map)
    select.disabled = guest
    _place(select, Vector4(1, 1, 1, 1), Vector4(-249, -78, -24, -23))
    if has_scenarios:
        _difficulty_slider(card)
    details_notice = _label(card, "", Rect2(), 16)
    _place(details_notice, Vector4(0.5, 1, 0.5, 1), Vector4(-300, -25, 300, -4))
    if lan_session != null:
        lan_notice = details_notice
    back.grab_focus()

func _limit_header_text(label: Label) -> void:
    label.autowrap_mode = TextServer.AUTOWRAP_OFF
    label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS

func _place(node: Control, anchors: Vector4, edges: Vector4) -> void:
    node.set_anchor(SIDE_LEFT, anchors.x)
    node.set_anchor(SIDE_TOP, anchors.y)
    node.set_anchor(SIDE_RIGHT, anchors.z)
    node.set_anchor(SIDE_BOTTOM, anchors.w)
    node.offset_left = edges.x
    node.offset_top = edges.y
    node.offset_right = edges.z
    node.offset_bottom = edges.w

func _section_backdrop(section: Control, art_name: String) -> void:
    var art := _image(section, load(DETAILS_ART + "GENERATE_MAP_DETAILS_%s_BACKGROUND_V1.png" % art_name), Rect2(), TextureRect.STRETCH_KEEP_ASPECT_COVERED)
    _place(art, Vector4(0, 0, 1, 1), Vector4(8, 49, -8, -8))

func _monster_grid(section: Control, roster: Array) -> void:
    var scroll := ScrollContainer.new()
    scroll.name = "MonsterRoster"
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
    scroll.follow_focus = true
    scroll.add_theme_constant_override("scrollbar_h_separation", SCROLLBAR_GAP)
    _style_map_scrollbar(scroll.get_v_scroll_bar(), "Monster roster scroll position")
    section.add_child(scroll)
    _place(scroll, Vector4(0, 0, 1, 1), Vector4(12, 62, -12, -14))
    var center := CenterContainer.new()
    center.name = "RosterCenter"
    center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    scroll.add_child(center)
    var grid := GridContainer.new()
    grid.name = "RosterGrid"
    grid.columns = 3
    grid.add_theme_constant_override("h_separation", 6)
    grid.add_theme_constant_override("v_separation", 8)
    center.add_child(grid)
    _populate_monster_grid(grid, roster)

func _populate_monster_grid(grid: GridContainer, roster: Array) -> void:
    for child in grid.get_children():
        grid.remove_child(child)
        child.queue_free()
    for profile in roster:
        _portrait_button(grid, profile, Vector2(106, 144), 86)

func _portrait_texture(profile: Dictionary) -> Texture2D:
    var path: String = profile.portrait
    if not portrait_textures.has(path):
        var texture := load(path) as Texture2D
        if profile.has("frame"):
            var frame := texture.get_image().get_region(profile.frame)
            # Crop transparent padding using visible pixels and retain the source colors.
            var start := frame.get_size()
            var end := Vector2i.ZERO
            for y in range(frame.get_height()):
                for x in range(frame.get_width()):
                    if frame.get_pixel(x, y).a >= 16.0 / 255.0:
                        start = start.min(Vector2i(x, y))
                        end = end.max(Vector2i(x + 1, y + 1))
            var crop := Rect2i(start, end - start).grow(2).intersection(Rect2i(Vector2i.ZERO, frame.get_size()))
            if crop.has_area():
                texture = ImageTexture.create_from_image(frame.get_region(crop))
        portrait_textures[path] = texture
    return portrait_textures[path]

func _rounded_style(color: Color, border: Color, radius: int, width: int) -> StyleBoxFlat:
    var style := StyleBoxFlat.new()
    style.bg_color = color
    style.border_color = border
    style.set_corner_radius_all(radius)
    style.set_border_width_all(width)
    return style

func _portrait_button(parent: Control, profile: Dictionary, dimensions: Vector2, frame_size: float) -> Button:
    var button := Button.new()
    button.name = profile.name.replace(" ", "")
    button.tooltip_text = "View %s details" % profile.name
    button.accessibility_name = button.tooltip_text
    button.custom_minimum_size = dimensions
    button.size = dimensions
    for state in ["normal", "hover", "pressed", "focus"]:
        var color := Color("bb884d") if state == "focus" else Color("745232")
        var fill := Color(0.27, 0.15, 0.08, 0.5) if state in ["hover", "pressed"] else Color.TRANSPARENT
        button.add_theme_stylebox_override(state, _rounded_style(fill, color, 0, 2) if state != "normal" else StyleBoxEmpty.new())
    var frame := _framed_panel(button, Rect2((dimensions.x - frame_size) * 0.5, 4, frame_size, frame_size))
    frame.name = "PortraitFrame"
    var margin := roundf(frame_size * 0.13)
    var art_size := frame_size - margin * 2
    _image(frame, _portrait_texture(profile), Rect2(margin, margin, art_size, art_size))
    _label(button, profile.name, Rect2(0, frame_size + 6, dimensions.x, dimensions.y - frame_size - 6), 28 if frame_size > 100 else 17)
    preload("res://scripts/ui/ui_sound.gd").bind_button(button)
    button.set_meta("monster_profile", profile)
    button.pressed.connect(func(): _open_monster_details(button.get_meta("monster_profile"), button))
    parent.add_child(button)
    return button

func _difficulty_slider(card: Control) -> void:
    if difficulty_rail == null:
        difficulty_rail = StyleBoxTexture.new()
        difficulty_rail.texture = DIFFICULTY_RAIL_ART
        difficulty_rail.texture_margin_left = 18.0
        difficulty_rail.texture_margin_right = 18.0

    var guest := lan_session != null and not _lan_host()
    var caption := _label(card, "Scenario · Host controls" if guest else "Scenario", Rect2(), 18)
    caption.name = "DifficultyCaption"
    _place(caption, Vector4(0.5, 1, 0.5, 1), Vector4(-190, -118, 190, -95))
    var track := _panel(card, Rect2(), difficulty_rail)
    track.name = "DifficultyRail"
    track.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _place(track, Vector4(0.5, 1, 0.5, 1), Vector4(-DIFFICULTY_WIDTH * 0.5, -86, DIFFICULTY_WIDTH * 0.5, -71))
    var fill := _fill(track, Rect2(DIFFICULTY_THUMB_SIZE * 0.5, 6, 0, 3), Color("d5994f"))

    var slider := HSlider.new()
    difficulty_slider = slider
    slider.name = "DifficultySlider"
    slider.accessibility_name = "Scenario"
    slider.tooltip_text = "Clear each difficulty to unlock the next."
    var difficulties: Array = details_biome.scenarios.TIER_NAMES
    slider.max_value = difficulties.size() - 1
    slider.step = 0.0
    slider.scrollable = false
    if guest:
        slider.editable = false
        slider.focus_mode = Control.FOCUS_NONE
        slider.tooltip_text = "Displays the host’s Scenario."
    for state in ["slider", "grabber_area", "grabber_area_highlight"]:
        slider.add_theme_stylebox_override(state, StyleBoxEmpty.new())
    slider.add_theme_stylebox_override("focus", _rounded_style(Color.TRANSPARENT, Color("b58750"), 5, 2))
    for icon in ["grabber", "grabber_highlight", "grabber_disabled"]:
        slider.add_theme_icon_override(icon, DIFFICULTY_THUMB_ART)
    card.add_child(slider)
    _place(slider, Vector4(0.5, 1, 0.5, 1), Vector4(-DIFFICULTY_WIDTH * 0.5, -100.5, DIFFICULTY_WIDTH * 0.5, -56.5))
    slider.drag_started.connect(_stop_difficulty_tween)
    slider.drag_ended.connect(func(_changed: bool): _snap_difficulty(roundi(slider.value)))
    slider.value_changed.connect(func(value: float):
        var available := minf(value, highest_unlocked_tier)
        if available != value:
            slider.set_value_no_signal(available)
        fill.size.x = DIFFICULTY_TRAVEL * available / maxf(slider.max_value, 1.0)
        if lan_session == null and (difficulty_tween == null or not difficulty_tween.is_running()):
            _highlight_difficulty(roundi(available)))

    if difficulty_selected_style == null:
        difficulty_selected_style = _rounded_style(Color("5f3c22"), Color("b58750"), 5, 1)
    for i in difficulties.size():
        var tier_name: String = difficulties[i]
        var tier := _button(card, "", Rect2(), _open_scenario_details.bind(i))
        tier.name = tier_name.replace(" ", "")
        tier.disabled = i > highest_unlocked_tier
        if tier.disabled:
            tier.focus_mode = Control.FOCUS_NONE
            tier.add_theme_stylebox_override("disabled", StyleBoxEmpty.new())
            _lock(tier, Rect2(55, 3, 20, 22))
            tier.tooltip_text = "%s locked. Clear %s to unlock." % [tier_name, difficulties[i - 1]]
        else:
            tier.icon = details_biome.scenario_icons[i]
            tier.tooltip_text = "View %s scenario details." % tier_name
        tier.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
        tier.accessibility_name = tier.tooltip_text
        tier.add_theme_stylebox_override("normal", difficulty_selected_style if i == 0 else StyleBoxEmpty.new())
        tier.add_theme_stylebox_override("pressed", _rounded_style(Color("5f3c22"), Color("b58750"), 5, 1))
        tier.add_theme_stylebox_override("hover", _rounded_style(Color("442919"), Color("926334"), 5, 1))
        tier.add_theme_stylebox_override("focus", _rounded_style(Color.TRANSPARENT, GOLD, 5, 2))
        var x := (float(i) / (difficulties.size() - 1) - 0.5) * DIFFICULTY_TRAVEL if difficulties.size() > 1 else 0.0
        _place(tier, Vector4(0.5, 1, 0.5, 1), Vector4(x - 65, -55, x + 65, -27))
        difficulty_buttons.append(tier)

func _locked_difficulty_rail_press(position: Vector2) -> bool:
    var rail := difficulty_slider.get_global_rect()
    if not rail.has_point(position):
        return false
    var scaled_half_thumb := rail.size.x * DIFFICULTY_THUMB_SIZE / (2.0 * DIFFICULTY_WIDTH)
    var value := inverse_lerp(rail.position.x + scaled_half_thumb, rail.end.x - scaled_half_thumb, position.x)
    return roundi(value * difficulty_slider.max_value) > highest_unlocked_tier

func _highlight_difficulty(tier: int) -> void:
    if tier == difficulty_tier:
        return
    difficulty_buttons[difficulty_tier].add_theme_stylebox_override("normal", StyleBoxEmpty.new())
    difficulty_tier = tier
    difficulty_buttons[tier].add_theme_stylebox_override("normal", difficulty_selected_style)
    if has_scenarios:
        var stage := BIOMES.describe(details_biome, tier)
        var waves: int = stage.wave_count
        details_card.get_node("WaveCount").text = "%d %s" % [waves, "wave" if waves == 1 else "waves"]
        details_card.get_node("MapPreview/ScenarioPreview").self_modulate = stage.get("preview_tint", Color.WHITE)
        var roster := details_card.get_node("Monsters/MonsterRoster") as ScrollContainer
        _populate_monster_grid(roster.get_node("RosterCenter/RosterGrid"), stage.monsters)
        if lan_session == null:
            roster.set_deferred("scroll_vertical", 0)
        details_boss.set_meta("monster_profile", stage.boss)

func _stop_difficulty_tween() -> void:
    if difficulty_tween != null:
        difficulty_tween.kill()
        difficulty_tween = null

func _snap_difficulty(tier: int) -> void:
    _stop_difficulty_tween()
    tier = clampi(tier, 0, highest_unlocked_tier)
    if lan_session != null:
        if _lan_host():
            lan_session.set_scenario(tier)
            difficulty_slider.value = int(lan_session.snapshot.get("scenario", difficulty_tier))
        return
    _highlight_difficulty(tier)
    if is_equal_approx(difficulty_slider.value, float(tier)):
        difficulty_slider.value = tier
        return
    difficulty_tween = difficulty_slider.create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
    difficulty_tween.tween_property(difficulty_slider, "value", float(tier), DIFFICULTY_SNAP_SECONDS)

func _open_monster_details(profile: Dictionary, opener: Button) -> void:
    _open_detail_popup("Monster", profile.name, _portrait_texture(profile), profile.lore, opener, _monster_details_stats.bind(profile))

func _open_scenario_details(tier: int) -> void:
    if tier > highest_unlocked_tier:
        return
    var profile: Dictionary = details_biome.details.scenario_details(tier)
    _open_detail_popup("Scenario", profile.name, details_biome.scenario_icons[tier], profile.lore, difficulty_buttons[tier], _scenario_details_stats.bind(profile.effects))

func _open_detail_popup(kind: String, title: String, texture: Texture2D, lore: String, opener: Button, render_stats: Callable) -> void:
    if is_instance_valid(detail_overlay):
        return
    detail_opener = opener
    for control in details_card.find_children("*", "Control", true, false):
        if control.focus_mode != Control.FOCUS_NONE:
            details_focus_modes[control] = control.focus_mode
            control.focus_mode = Control.FOCUS_NONE

    detail_overlay = Control.new()
    detail_overlay.name = kind + "DetailsOverlay"
    detail_overlay.z_index = 10
    canvas.add_child(detail_overlay)
    detail_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    var capture := BackBufferCopy.new()
    capture.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
    detail_overlay.add_child(capture)
    var backdrop := ColorRect.new()
    backdrop.name = "Backdrop"
    backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
    var shader := Shader.new()
    shader.code = "shader_type canvas_item; uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap; void fragment() { COLOR = vec4(textureLod(screen_tex, SCREEN_UV, 3.0).rgb * 0.49, 1.0); }"
    var material := ShaderMaterial.new()
    material.shader = shader
    backdrop.material = material
    detail_overlay.add_child(backdrop)
    backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    backdrop.gui_input.connect(func(event: InputEvent):
        if (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed) or (event is InputEventScreenTouch and event.pressed):
            _close_detail_popup())

    detail_sheet = _panel(detail_overlay, Rect2(content.get_rect().get_center() - DETAIL_SHEET_SIZE * 0.5, DETAIL_SHEET_SIZE), details_skin)
    detail_sheet.name = kind + "Details"
    var sheet := detail_sheet
    if detail_close_skin == null:
        detail_close_skin = _skin(CLOSE_BUTTON_ART, Rect2i(116, 117, 1022, 1019), Vector2i(50, 50), Vector2(9, 9))
    var close := _button(sheet, "X", Rect2(754, 19, 50, 50), _close_detail_popup, detail_close_skin)
    close.name = "Close" + kind + "Details"
    close.accessibility_name = "Close %s details" % kind.to_lower()
    close.tooltip_text = close.accessibility_name
    close.add_theme_font_size_override("font_size", 25)
    close.add_theme_stylebox_override("focus", _rounded_style(Color.TRANSPARENT, Color("be925a"), 5, 2))
    _limit_header_text(_label(sheet, title, Rect2(25, 15, 705, 56), 36, HORIZONTAL_ALIGNMENT_LEFT))
    _detail_popup_body(sheet, kind, texture, lore, render_stats)
    close.grab_focus()

func _detail_popup_body(sheet: Panel, kind: String, texture: Texture2D, lore: String, render_stats: Callable) -> void:
    var scroll := ScrollContainer.new()
    scroll.name = kind + "Information"
    scroll.position = Vector2(24, 83)
    scroll.size = sheet.size - Vector2(48, 107)
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
    scroll.focus_mode = Control.FOCUS_ALL
    scroll.accessibility_name = "%s information" % kind
    sheet.add_child(scroll)

    var body := VBoxContainer.new()
    body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    body.add_theme_constant_override("separation", 12)
    scroll.add_child(body)
    var overview := HBoxContainer.new()
    overview.add_theme_constant_override("separation", 24)
    body.add_child(overview)

    var frame := _panel(overview, Rect2(), details_section_skin)
    frame.custom_minimum_size = Vector2(284, 250)
    frame.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
    frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var preview := _image(frame, texture, Rect2())
    preview.name = "Preview"
    var margin := 44.0 if kind == "Scenario" else 19.0
    _place(preview, Vector4(0, 0, 1, 1), Vector4(margin, margin, -margin, -margin))

    var stats := VBoxContainer.new()
    stats.name = "Stats"
    stats.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    stats.add_theme_constant_override("separation", 7)
    overview.add_child(stats)
    render_stats.call(stats)

    var divider := _fill(body, Rect2(), Color("855334cc"))
    divider.custom_minimum_size.y = 2.0
    _label(body, "Lore", Rect2(), 24, HORIZONTAL_ALIGNMENT_LEFT)
    _label(body, lore, Rect2(), 21, HORIZONTAL_ALIGNMENT_LEFT).name = "Lore"

func _monster_details_stats(stats: VBoxContainer, profile: Dictionary) -> void:
    _label(stats, "Combat stats", Rect2(), 25, HORIZONTAL_ALIGNMENT_LEFT)
    _stat_row(stats, STAT_ICON.Kind.HEALTH, "HP", "%d HP" % profile.hp)
    _stat_row(stats, STAT_ICON.Kind.MOVEMENT, "Move speed", ("%.2f" % profile.speed).rstrip("0").rstrip("."))
    _stat_row(stats, STAT_ICON.Kind.ATTACK, "Attack", profile.attack)
    _stat_row(stats, STAT_ICON.Kind.COOLDOWN, "Cooldown", profile.cooldown)
    if not profile.get("mechanics", "").is_empty():
        var mechanics := _label(stats, profile.mechanics, Rect2(), 18, HORIZONTAL_ALIGNMENT_LEFT)
        mechanics.name = "Mechanics"
        mechanics.add_theme_color_override("font_color", Color("d9b991"))


func _scenario_details_stats(stats: VBoxContainer, effects: Array) -> void:
    _label(stats, "Scenario effects", Rect2(), 25, HORIZONTAL_ALIGNMENT_LEFT)
    for effect: String in effects:
        _label(stats, effect, Rect2(), 20, HORIZONTAL_ALIGNMENT_LEFT)

func _stat_row(parent: VBoxContainer, kind: STAT_ICON.Kind, title: String, value: String) -> void:
    var multiline := "\n" in value
    var row := HBoxContainer.new()
    row.add_theme_constant_override("separation", 9)
    parent.add_child(row)
    var icon := STAT_ICON.new(kind)
    icon.name = "Icon"
    icon.size_flags_vertical = Control.SIZE_SHRINK_BEGIN if multiline else Control.SIZE_SHRINK_CENTER
    row.add_child(icon)
    var reading := _label(row, value, Rect2(), 20, HORIZONTAL_ALIGNMENT_LEFT)
    reading.name = "Value"
    reading.accessibility_name = "%s: %s" % [title, value]
    reading.size_flags_horizontal = Control.SIZE_EXPAND_FILL

func _close_detail_popup() -> void:
    if not is_instance_valid(detail_overlay):
        return
    canvas.remove_child(detail_overlay)
    detail_overlay.queue_free()
    detail_overlay = null
    detail_sheet = null
    for control in details_focus_modes:
        if is_instance_valid(control):
            control.focus_mode = details_focus_modes[control]
    details_focus_modes.clear()
    if is_instance_valid(detail_opener):
        detail_opener.grab_focus()
    detail_opener = null

func _fill(parent: Control, rect: Rect2, color: Color) -> ColorRect:
    var line := ColorRect.new()
    line.position = rect.position
    line.size = rect.size
    line.color = color
    line.mouse_filter = Control.MOUSE_FILTER_IGNORE
    parent.add_child(line)
    return line

func _cancel_selection() -> void:
    if lan_session != null:
        if _lan_host():
            lan_session.back_map()
        else:
            lan_session.leave_room()
        return
    selection_cancelled.emit()
    if get_tree().current_scene == self:
        get_node("/root/HUDTransition").change_scene_to("res://scenes/Main.tscn")

func _select_map() -> void:
    if lan_session != null:
        if _lan_host():
            lan_session.confirm_map()
        return
    if local_flow_preview:
        if is_instance_valid(details_notice):
            details_notice.text = "Character selection is not connected in this preview."
        return
    if has_scenarios and difficulty_tier != details_biome.progress.allowed_tier(difficulty_tier, progress_path):
        _snap_difficulty(0)
        details_notice.text = "Clear the previous difficulty to unlock this scenario."
        return
    var selected_tier := difficulty_tier
    var selected_entry := details_entry_scene
    var selected_biome := details_biome
    var selected_progress := progress_path
    map_selected.emit(details_id, selected_tier)
    if get_tree().current_scene == self:
        get_node("/root/HUDTransition").change_scene_to(selected_entry, func(entry: Node):
            entry.configure_biome(selected_biome)
            entry.difficulty_tier = selected_tier
            entry.progress_path = selected_progress)

func _back_from_details() -> void:
    if lan_session == null:
        show_selection()
    elif _lan_host():
        lan_session.back_map()
    else:
        lan_session.leave_room()
