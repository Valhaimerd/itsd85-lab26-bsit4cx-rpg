extends Control

signal composing_changed(open: bool)

const TEXT_COLOR := Color("ffe1aa")
const SYSTEM_COLOR := Color("dfb987")
const COMPACT_SIZE := Vector2(304, 92)
const BUTTON_SIZE := 56.0
const GAP := 8.0
const HOLD_MSEC := 11000
const LIFETIME_MSEC := 15000

var _session: Node
var _arena := false
var _available := true
var _safe := Rect2()
var _obstacles: Array = []
var _keyboard_height := 0
var _saved_quit_on_back := false
var _owns_quit_on_back := false
var _last_focus: Control
var _chat: Button
var _compact: Panel
var _compact_bottom := 0.0
var _panel: Panel
var _shade: ColorRect
var _heading: Label
var _close: Button
var _scroll: ScrollContainer
var _entries: VBoxContainer
var _status: Label
var _unread: Button
var _edit: LineEdit
var _send: Button
var _scroll_target := 0.0
var _scroll_pending := false
var _stay_at_bottom := true
var _has_unread := false
var _pending_draft := ""
var _submitting := false

func configure(session: Node, arena: bool) -> void:
    _session = session
    _arena = arena

func _ready() -> void:
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    theme = _chat_theme()
    _compact = Panel.new()
    _compact.name = "CompactFeed"
    _compact.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _compact.clip_contents = true
    _compact.add_theme_stylebox_override("panel", _surface(Color(0.10, 0.065, 0.055, 0.72), Color(0.49, 0.35, 0.25, 0.6)))
    add_child(_compact)
    _chat = _button("Chat", "", self, open_chat)
    _chat.tooltip_text = "Party chat"
    _chat.accessibility_name = "Open party chat"
    _chat.draw.connect(_draw_bubble)

    if not _arena:
        _shade = ColorRect.new()
        _shade.color = Color(0.06, 0.036, 0.025, 0.48)
        _shade.mouse_filter = Control.MOUSE_FILTER_STOP
        add_child(_shade)
        _shade.hide()
    _panel = Panel.new()
    _panel.name = "HistoryPanel"
    _panel.mouse_filter = Control.MOUSE_FILTER_STOP
    add_child(_panel)
    _panel.hide()
    _heading = Label.new()
    _heading.text = "Party Chat"
    _heading.add_theme_font_size_override("font_size", 22)
    _panel.add_child(_heading)
    _close = _button("CloseChat", "×", _panel, close_chat)
    _close.accessibility_name = "Close party chat"
    _scroll = ScrollContainer.new()
    _scroll.name = "Scroll"
    _scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    _scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_RESERVE
    _panel.add_child(_scroll)
    _entries = VBoxContainer.new()
    _entries.name = "Entries"
    _entries.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _entries.add_theme_constant_override("separation", 5)
    _scroll.add_child(_entries)
    _scroll.get_v_scroll_bar().value_changed.connect(_on_scroll)
    _scroll.get_v_scroll_bar().changed.connect(_on_scroll_bounds_changed)
    _status = Label.new()
    _status.name = "SendStatus"
    _status.clip_text = true
    _status.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
    _status.add_theme_color_override("font_color", SYSTEM_COLOR)
    _panel.add_child(_status)
    _unread = _button("Unread", "New messages ↓", _panel, _jump_to_latest)
    _unread.hide()
    _edit = LineEdit.new()
    _edit.name = "Message"
    _edit.accessibility_name = "Party message"
    _edit.placeholder_text = "Write a message…"
    _edit.keep_editing_on_text_submit = true
    _edit.text_submitted.connect(_submit)
    _panel.add_child(_edit)
    _send = _button("Send", "Send", _panel, func(): _submit(_edit.text))
    if OS.has_feature("mobile"):
        _send.focus_mode = Control.FOCUS_NONE

    _session.chat_entry_added.connect(_entry_added)
    _session.chat_rejected.connect(_chat_rejected)
    _sync_history()
    if not _safe.has_area():
        _safe = get_viewport_rect()
    _layout()

func _input(event: InputEvent) -> void:
    if event.is_action_pressed("ui_cancel") and handle_back():
        get_viewport().set_input_as_handled()
        return
    if is_chat_open() and _edit.has_focus():
        # Wait for release so hiding the keyboard cannot move Send during a tap.
        var pointer_released: bool = (
            (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed)
            or (event is InputEventScreenTouch and not event.pressed and not event.canceled)
        )
        if pointer_released:
            var point: Vector2 = _edit.get_global_transform_with_canvas().affine_inverse() * event.position
            if not Rect2(Vector2.ZERO, _edit.size).has_point(point):
                _dismiss_keyboard()
    if event is InputEventKey and event.pressed and not event.echo and not is_chat_open():
        if event.keycode in [KEY_ENTER, KEY_KP_ENTER] and not (event.alt_pressed or event.ctrl_pressed or event.meta_pressed):
            if open_chat():
                get_viewport().set_input_as_handled()

func _notification(what: int) -> void:
    if what == NOTIFICATION_WM_GO_BACK_REQUEST:
        handle_back()

func _exit_tree() -> void:
    if _owns_quit_on_back:
        get_tree().quit_on_go_back = _saved_quit_on_back
        _owns_quit_on_back = false

func _process(_delta: float) -> void:
    if is_chat_open() and OS.has_feature("mobile"):
        var height := DisplayServer.virtual_keyboard_get_height()
        if height != _keyboard_height:
            _keyboard_height = height
            _layout_panel()
    if not _compact.visible:
        return
    _fade_compact()

func is_chat_open() -> bool:
    return is_instance_valid(_panel) and _panel.visible

func open_chat() -> bool:
    if not is_visible_in_tree() or is_chat_open() or not _available or not _session.can_chat():
        return false
    _last_focus = get_viewport().gui_get_focus_owner()
    _panel.show()
    if is_instance_valid(_shade):
        _shade.show()
    if OS.has_feature("mobile") and not _owns_quit_on_back:
        _saved_quit_on_back = get_tree().quit_on_go_back
        get_tree().quit_on_go_back = false
        _owns_quit_on_back = true
    _layout()
    if _stay_at_bottom:
        _jump_to_latest()
    elif _has_unread:
        _queue_scroll(_scroll_target)
    composing_changed.emit(true)
    _edit.edit()
    return true

func close_chat() -> void:
    if not is_chat_open():
        return
    _edit.release_focus()
    _panel.hide()
    if is_instance_valid(_shade):
        _shade.hide()
    _keyboard_height = 0
    _layout()
    if is_instance_valid(_last_focus) and _last_focus.is_visible_in_tree():
        _last_focus.grab_focus()
    # Android emits its quit-handling signal after the Back notification returns.
    if _owns_quit_on_back:
        _restore_quit_on_back.call_deferred()
    composing_changed.emit(false)

func handle_back() -> bool:
    if not is_chat_open():
        return false
    if OS.has_feature("mobile") and DisplayServer.virtual_keyboard_get_height() > 0:
        _dismiss_keyboard()
    else:
        close_chat()
    return true

func _dismiss_keyboard() -> void:
    _edit.release_focus()
    if OS.has_feature("mobile"):
        DisplayServer.virtual_keyboard_hide()

func _restore_quit_on_back() -> void:
    if _owns_quit_on_back and not is_chat_open():
        get_tree().quit_on_go_back = _saved_quit_on_back
        _owns_quit_on_back = false

func set_chat_available(available: bool) -> void:
    if _available == available:
        return
    _available = available
    if not is_node_ready():
        return
    if not available:
        close_chat()
    _layout()

func apply_layout(safe: Rect2, obstacles := []) -> void:
    if _safe == safe and _obstacles == obstacles:
        return
    _safe = safe
    _obstacles = obstacles.duplicate()
    if is_node_ready():
        _layout()

func _layout() -> void:
    _chat.hide()
    _compact.hide()
    _compact_bottom = 0.0
    if not _safe.has_area():
        return
    if _arena and _available and not is_chat_open():
        var interior := _safe.grow(-10.0)
        for width: float in [COMPACT_SIZE.x, 230.0, 148.0, 0.0]:
            var feed_width := clampf(width, 0.0, maxf(interior.size.x - BUTTON_SIZE - GAP, 0.0))
            var group_size := Vector2(feed_width + BUTTON_SIZE + (GAP if feed_width > 0.0 else 0.0), COMPACT_SIZE.y if feed_width > 0.0 else BUTTON_SIZE)
            var preferred := Vector2(interior.get_center().x - interior.size.x * 0.11 - group_size.x * 0.5, interior.end.y - group_size.y)
            var placement := _clear_placement(interior, group_size, preferred)
            if not placement.has_area():
                continue
            _compact.position.x = placement.position.x
            _compact.size.x = feed_width
            _compact_bottom = placement.end.y
            if _session.can_chat():
                _chat.position = Vector2(placement.end.x - BUTTON_SIZE, placement.end.y - BUTTON_SIZE)
                _chat.size = Vector2.ONE * BUTTON_SIZE
                _chat.show()
            _rebuild_compact()
            break
    _layout_panel()

func _layout_panel() -> void:
    if not is_chat_open():
        return
    if is_instance_valid(_shade):
        _shade.size = get_viewport_rect().size
    var interior := _safe.grow(-10.0)
    if _keyboard_height > 0:
        var window_height := DisplayServer.window_get_size().y
        if window_height > 0:
            var screen := DisplayServer.window_get_current_screen()
            var screen_bottom := DisplayServer.screen_get_position(screen).y + DisplayServer.screen_get_size(screen).y
            var keyboard_top := screen_bottom - _keyboard_height - DisplayServer.window_get_position().y
            var view := get_viewport_rect()
            var visible_bottom := view.position.y + keyboard_top * view.size.y / float(window_height)
            interior.size.y = minf(interior.end.y, visible_bottom - 6.0) - interior.position.y
    var placement := Rect2()
    for target_size: Vector2 in [Vector2(500, 330), Vector2(440, 248), Vector2(370, 174), Vector2(290, 90), Vector2(190, 48)]:
        var dimensions := Vector2(minf(target_size.x, interior.size.x), minf(target_size.y, interior.size.y))
        var preferred := interior.get_center() - dimensions * 0.5
        if _arena:
            preferred.x = lerpf(interior.position.x, preferred.x, 0.65)
            preferred.y = interior.end.y - dimensions.y
        placement = _clear_placement(interior, dimensions, preferred)
        if placement.has_area():
            break
    if not placement.has_area() and _keyboard_height > 0 and interior.size.x >= 150.0 and interior.size.y >= 48.0:
        # The IME can leave only the combat-control strip. Gameplay input is
        # suspended while composing, so it can temporarily hold the composer.
        var dimensions := Vector2(minf(290.0, interior.size.x), 48.0)
        placement = Rect2(Vector2(interior.get_center().x - dimensions.x * 0.5, interior.end.y - dimensions.y), dimensions)
    if not placement.has_area() or placement.size.y < 48.0:
        return

    _panel.position = placement.position
    _panel.size = placement.size
    var show_history := placement.size.y >= 160.0
    var show_header := placement.size.y >= 84.0
    var composer := Rect2(10.0, placement.size.y - 44.0, placement.size.x - 20.0, 36.0)
    _heading.visible = show_header
    _heading.position = Vector2(12, 8)
    _close.visible = show_header
    _close.position = Vector2(placement.size.x - 45.0, 6.0)
    _close.size = Vector2(36.0, 36.0)
    _scroll.visible = show_history
    _scroll.position = Vector2(10, 47)
    _scroll.size = Vector2(placement.size.x - 20.0, maxf(0.0, composer.position.y - 82.0))
    _status.visible = show_history
    _status.position = Vector2(12, composer.position.y - 31.0)
    _unread.position = Vector2(placement.size.x - 157.0, composer.position.y - 33.0)
    _unread.size = Vector2(147, 28)
    _edit.position = composer.position
    _edit.size = Vector2(composer.size.x - 70.0, composer.size.y)
    _send.position = Vector2(composer.end.x - 62.0, composer.position.y)
    _send.size = Vector2(62.0, composer.size.y)
    _update_unread()
    if _stay_at_bottom:
        _queue_scroll(-1.0)

func _clear_placement(interior: Rect2, dimensions: Vector2, preferred: Vector2) -> Rect2:
    if dimensions.x <= 0 or dimensions.y <= 0 or dimensions.x > interior.size.x or dimensions.y > interior.size.y:
        return Rect2()
    preferred = preferred.clamp(interior.position, interior.end - dimensions)
    var xs := [preferred.x]
    var ys := [preferred.y]
    for rect: Rect2 in _obstacles:
        var occupied := rect.grow(6.0)
        xs.append(occupied.position.x - dimensions.x)
        xs.append(occupied.end.x)
        ys.append(occupied.position.y - dimensions.y)
        ys.append(occupied.end.y)

    var best := Rect2()
    var best_distance := INF
    for y: float in ys:
        if y < interior.position.y or y > interior.end.y - dimensions.y:
            continue
        for x: float in xs:
            if x < interior.position.x or x > interior.end.x - dimensions.x:
                continue
            var candidate := Rect2(Vector2(x, y), dimensions)
            var distance := absf(preferred.x - x) + absf(preferred.y - y) * 1.5
            if distance < best_distance and not _overlaps_controls(candidate):
                best = candidate
                best_distance = distance
    return best

func _overlaps_controls(candidate: Rect2) -> bool:
    for rect: Rect2 in _obstacles:
        if candidate.intersects(rect.grow(6.0)):
            return true
    return false

func _entry_added(_entry: Dictionary) -> void:
    var removed_height := _sync_history()
    if not _stay_at_bottom:
        var current := _scroll_target if _scroll_pending or (not is_chat_open() and _has_unread) else float(_scroll.scroll_vertical)
        _scroll_target = maxf(0.0, current - removed_height)
        _has_unread = true
        _update_unread()
    if is_chat_open():
        if _stay_at_bottom:
            _jump_to_latest()
        else:
            _queue_scroll(_scroll_target)
    elif _arena and _available:
        _rebuild_compact()

func _sync_history() -> float:
    var history: Array[Dictionary] = _session.chat_history
    var removed_height := 0.0
    while _entries.get_child_count() > 0:
        var first := _entries.get_child(0) as Label
        if not history.is_empty() and first.get_meta("sequence") == history[0].sequence:
            break
        removed_height += first.size.y + _entries.get_theme_constant("separation")
        _entries.remove_child(first)
        first.queue_free()
    for index in range(_entries.get_child_count(), history.size()):
        var line := _entry_label(history[index])
        line.set_meta("sequence", history[index].sequence)
        _entries.add_child(line)
    return removed_height

func _entry_label(entry: Dictionary) -> Label:
    var label := Label.new()
    var system: bool = entry.kind == "system"
    label.text = entry.text if system else "%s: %s" % [entry.author, entry.text]
    label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    label.add_theme_color_override("font_color", SYSTEM_COLOR if system else TEXT_COLOR)
    label.mouse_filter = Control.MOUSE_FILTER_IGNORE
    return label

func _rebuild_compact() -> void:
    for child in _compact.get_children():
        _compact.remove_child(child)
        child.queue_free()
    if _compact.size.x < 30.0 or _compact_bottom <= 0.0:
        return
    var history: Array[Dictionary] = _session.chat_history
    var remaining := 3
    var now := Time.get_ticks_msec()
    var height := 4.0
    for index in range(history.size() - 1, -1, -1):
        var entry := history[index]
        if now - int(entry.received_msec) >= LIFETIME_MSEC:
            break
        var line := _entry_label(entry)
        line.set_meta("received_msec", entry.received_msec)
        line.clip_text = true
        line.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
        _compact.add_child(line)
        line.size.x = _compact.size.x - 16.0
        var count := mini(remaining, line.get_line_count())
        line.max_lines_visible = count
        var row_height := 0
        for row in count:
            row_height += line.get_line_height(row)
        row_height += maxi(count - 1, 0) * line.get_theme_constant("line_spacing")
        line.size.y = row_height
        height += line.size.y
        line.position = Vector2(8.0, -height)
        remaining -= count
        if remaining <= 0:
            break

    _compact.size.y = height + 4.0
    _compact.position.y = _compact_bottom - _compact.size.y
    for line: Label in _compact.get_children():
        line.position.y += _compact.size.y
    _compact.visible = _compact.get_child_count() > 0
    if _compact.visible:
        _fade_compact()

func _fade_compact() -> void:
    var now := Time.get_ticks_msec()
    var strongest := 0.0
    for line: Label in _compact.get_children():
        var age := now - int(line.get_meta("received_msec"))
        if age >= LIFETIME_MSEC:
            _rebuild_compact()
            return
        line.modulate.a = clampf(float(LIFETIME_MSEC - age) / (LIFETIME_MSEC - HOLD_MSEC), 0.0, 1.0)
        strongest = maxf(strongest, line.modulate.a)
    _compact.self_modulate.a = strongest

func _on_scroll(_value: float) -> void:
    if _scroll_pending or not _scroll.is_visible_in_tree():
        return
    var bar := _scroll.get_v_scroll_bar()
    _stay_at_bottom = bar.value + bar.page >= bar.max_value - 1.0
    if _stay_at_bottom:
        _has_unread = false
        _update_unread()

func _on_scroll_bounds_changed() -> void:
    if _stay_at_bottom and _scroll.is_visible_in_tree():
        var bar := _scroll.get_v_scroll_bar()
        bar.value = bar.max_value

func _jump_to_latest() -> void:
    _stay_at_bottom = true
    _has_unread = false
    _update_unread()
    _queue_scroll(-1.0)

func _queue_scroll(target: float) -> void:
    _scroll_target = target
    if not _scroll_pending:
        _scroll_pending = true
        _restore_scroll.call_deferred()

func _restore_scroll() -> void:
    if not is_inside_tree():
        return
    if not _scroll.is_visible_in_tree():
        _scroll_pending = false
        return
    var bar := _scroll.get_v_scroll_bar()
    bar.value = bar.max_value if _scroll_target < 0.0 else _scroll_target
    _scroll_pending = false

func _update_unread() -> void:
    _unread.visible = _has_unread and _scroll.is_visible_in_tree()
    var status_width := _unread.position.x - 20.0 if _unread.visible else _panel.size.x - 24.0
    _status.size = Vector2(maxf(0.0, status_width), 25.0)
    var controls: Array[Control] = []
    for item: Control in [_close, _unread, _edit, _send]:
        if item.visible and item.focus_mode != Control.FOCUS_NONE:
            controls.append(item)
    for i in controls.size():
        var item := controls[i]
        item.focus_next = item.get_path_to(controls[(i + 1) % controls.size()])
        item.focus_previous = item.get_path_to(controls[(i - 1 + controls.size()) % controls.size()])

func _show_status(message: String) -> void:
    _status.text = message
    _status.tooltip_text = message

func _chat_rejected(message: String) -> void:
    if not _submitting:
        if _edit.text.is_empty() and not _pending_draft.is_empty():
            _edit.text = _pending_draft
            _edit.caret_column = _edit.text.length()
        _pending_draft = ""
    _show_status(message)

func _submit(message: String) -> void:
    if not is_chat_open() or not _available:
        return
    _submitting = true
    var sent: bool = _session.send_chat_message(message)
    _submitting = false
    if sent:
        _pending_draft = message
        _edit.clear()
        _show_status("")

func _button(node_name: String, caption: String, parent: Control, callback: Callable) -> Button:
    var result := Button.new()
    result.name = node_name
    result.text = caption
    result.pressed.connect(callback)
    preload("res://scripts/ui/ui_sound.gd").bind_button(result)
    parent.add_child(result)
    return result

func _draw_bubble() -> void:
    var center := _chat.size * 0.5
    var points := PackedVector2Array([
        Vector2(-12, -9), Vector2(12, -9), Vector2(12, 6), Vector2(-3, 6),
        Vector2(-9, 11), Vector2(-9, 6), Vector2(-12, 6), Vector2(-12, -9),
    ])
    for i in points.size():
        points[i] += center
    _chat.draw_polyline(points, TEXT_COLOR, 1.7, true)
    for x in [-6.0, 0.0, 6.0]:
        _chat.draw_circle(center + Vector2(x, -1), 1.25, TEXT_COLOR, true, -1.0, true)

func _chat_theme() -> Theme:
    var result := Theme.new()
    result.default_font_size = 19
    result.set_color("font_color", "Label", TEXT_COLOR)
    var focus := _surface(Color.TRANSPARENT, TEXT_COLOR)
    focus.draw_center = false
    focus.set_border_width_all(2)
    result.set_stylebox("panel", "Panel", _surface(Color("231810f5"), Color("836349")))
    result.set_stylebox("panel", "ScrollContainer", _surface(Color("180f0bba"), Color("4c3628")))
    result.set_color("font_color", "LineEdit", TEXT_COLOR)
    result.set_stylebox("focus", "LineEdit", focus)
    result.set_stylebox("normal", "LineEdit", _surface(Color("170f0b"), Color("76563b")))
    var fills := {"normal": "4a3224", "hover": "634530", "pressed": "352318", "disabled": "32251d"}
    for state: String in fills:
        result.set_stylebox(state, "Button", _surface(Color(fills[state]), Color("907052")))
    result.set_stylebox("focus", "Button", focus)
    for color_name in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color"]:
        result.set_color(color_name, "Button", TEXT_COLOR)
    return result

func _surface(fill: Color, edge: Color) -> StyleBoxFlat:
    var style := StyleBoxFlat.new()
    style.bg_color = fill
    style.border_color = edge
    style.set_border_width_all(1)
    style.set_corner_radius_all(3)
    style.content_margin_left = 7.0
    style.content_margin_right = 7.0
    style.content_margin_top = 2.0
    style.content_margin_bottom = 2.0
    return style
