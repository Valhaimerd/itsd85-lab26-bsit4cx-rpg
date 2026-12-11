extends Control

signal singleplayer_requested

const CANVAS := Vector2(1280, 720)
const CLOTH_CENTER_X := 965.0
const OPTIONS_SIZE := Vector2(760, 568)
const UI_SETTINGS := preload("res://scripts/ui/ui_settings.gd")
const LOBBY_PANEL := Rect2(725, 177, 514, 444)
const PLAYER_NAME_HINT := "Up to 12 letters or digits"
const SESSION := preload("res://scripts/multiplayer/lan_session.gd")
const PARTY_CHAT := preload("res://scripts/ui/lan_party_chat.gd")
const LATENCY := preload("res://scripts/multiplayer/lan_latency.gd")
const MENU_CONTROLS := "res://assets/ui/menu/Main Menu/Controls/"
const BACKGROUND := preload("res://scripts/ui/menu_background.gd")
const BADGES := preload("res://scripts/ui/player_badge_style.gd")
const PROGRESS := preload("res://scripts/solo_stage_progress.gd")
const ASSETS := "res://assets/ui/menu/"
const GOLD := Color("ffe1aa")
@export var initial_page := "main"
@export var settings_path := UI_SETTINGS.DEFAULT_PATH

var page := ""
var canvas: Control
var content: Control
var cloth: TextureRect
var logo: TextureRect
var keyboard_field: LineEdit
var last_keyboard_height := 0
var button_skin: StyleBoxTexture
var close_skin: StyleBoxTexture
var panel_skin: StyleBoxTexture
var options_overlay: Control
var options_shade: ColorRect
var options_panel: Panel
var occupied_seat_skin: StyleBoxTexture
var open_seat_skin: StyleBoxTexture
var lan_session: Node
var join_address := ""
var lan_message := ""
var progress_path := PROGRESS.PATH
var lobby_seats: Array[Panel] = []
var lobby_start: Button
var lobby_status: Label
var lobby_chat_button: Button
var party_chat: Control
var join_button: Button
var enter_ip_button: Button
var host_field: LineEdit
var room_list: ScrollContainer
var room_rows: VBoxContainer
var room_message: Label
var room_cards: Dictionary[String, Button] = {}
var connecting := false
var field_skin: StyleBoxTexture

func configure_lan(session: Node) -> void:
    lan_session = session

func _ready() -> void:
    var settings := UI_SETTINGS.load_settings(settings_path)
    Engine.max_fps = UI_SETTINGS.read_max_fps(settings)
    for bus in ["Music", "SFX"]:
        if AudioServer.get_bus_index(bus) < 0:
            AudioServer.add_bus()
            AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
        _set_audio(bus, float(settings.get_value("audio", bus, 1.0)), false)
    texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(BACKGROUND.new())
    button_skin = _skin(MENU_CONTROLS + "GENERATE_MENU_ACTION_BUTTON_V1.png", Rect2i(46, 215, 2081, 292), Vector2i(360, 62), Vector2(13, 12))
    close_skin = _skin(MENU_CONTROLS + "GENERATE_MENU_CLOSE_BUTTON_V1.png", Rect2i(116, 117, 1022, 1019), Vector2i(50, 50), Vector2(9, 9))
    panel_skin = _skin(MENU_CONTROLS + "GENERATE_MENU_PANEL_V1.png", Rect2i(35, 161, 1466, 699), Vector2i(622, 297), Vector2(32, 30))
    field_skin = _skin(ASSETS + "Shared/Text Field/Text Field Source.png", Rect2i(95, 191, 1982, 341), Vector2i(396, 68), Vector2(22, 18))
    field_skin.content_margin_left = 16
    field_skin.content_margin_right = 16
    canvas = Control.new()
    canvas.z_index = 10
    canvas.size = CANVAS
    canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(canvas)
    cloth = TextureRect.new()
    cloth.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    cloth.stretch_mode = TextureRect.STRETCH_SCALE
    var cloth_atlas := AtlasTexture.new()
    cloth_atlas.atlas = load(ASSETS + "Main Menu/Cloth/GENERATE_MENU_VERTICAL_CLOTH_V1.png")
    cloth_atlas.region = Rect2(28, 0, 1030, 1448)
    cloth.texture = cloth_atlas
    cloth.mouse_filter = Control.MOUSE_FILTER_IGNORE
    canvas.add_child(cloth)
    logo = TextureRect.new()
    logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    var logo_atlas := AtlasTexture.new()
    logo_atlas.atlas = load("res://assets/ui/branding/GENERATE_DARK_BEBU_WORDMARK_V1.png")
    logo_atlas.region = Rect2(31, 90, 2110, 536)
    logo.texture = logo_atlas
    logo.accessibility_name = "Dark Bebu RPG"
    logo.size = Vector2(480, 152)
    logo.position = Vector2(CLOTH_CENTER_X - logo.size.x * 0.5, 12)
    logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
    canvas.add_child(logo)
    content = Control.new()
    content.size = CANVAS
    content.position.x = CLOTH_CENTER_X - 982.0
    content.mouse_filter = Control.MOUSE_FILTER_IGNORE
    canvas.add_child(content)
    get_viewport().size_changed.connect(_layout)
    if lan_session != null:
        lan_session.room_changed.connect(_room_changed)
        lan_session.connection_failed.connect(_connection_failed)
    show_page(initial_page)

func _skin(path: String, area: Rect2i, dimensions: Vector2i, margins: Vector2) -> StyleBoxTexture:
    var texture := load(path) as Texture2D
    assert(texture != null, "Missing menu asset: " + path)
    var image := texture.get_image().get_region(area)
    image.resize(dimensions.x, dimensions.y, Image.INTERPOLATE_LANCZOS)
    var skin := StyleBoxTexture.new()
    skin.texture = ImageTexture.create_from_image(image)
    skin.texture_margin_left = margins.x
    skin.texture_margin_right = margins.x
    skin.texture_margin_top = margins.y
    skin.texture_margin_bottom = margins.y
    skin.set_content_margin_all(0)
    return skin

func _process(_delta: float) -> void:
    if OS.has_feature("mobile"):
        var height := DisplayServer.virtual_keyboard_get_height() if is_instance_valid(keyboard_field) and keyboard_field.has_focus() else 0
        if height != last_keyboard_height:
            last_keyboard_height = height
            _layout()

func _exit_tree() -> void:
    if page == "join" and is_instance_valid(lan_session):
        lan_session.stop_discovery()

func _input(event: InputEvent) -> void:
    if page == "options" and event.is_action_pressed("ui_cancel"):
        get_viewport().set_input_as_handled()
        show_page("main")
    elif page == "join" and event.is_action_pressed("ui_cancel"):
        get_viewport().set_input_as_handled()
        if last_keyboard_height > 0 and is_instance_valid(keyboard_field) and keyboard_field.has_focus():
            keyboard_field.release_focus()
        else:
            _leave_to_multiplayer()

func _layout() -> void:
    var view := get_viewport_rect().size
    var safe := Rect2(Vector2.ZERO, view)
    if OS.has_feature("mobile"):
        var window_size := Vector2(DisplayServer.window_get_size())
        var window_position := Vector2(DisplayServer.window_get_position())
        if window_size.x > 0 and window_size.y > 0:
            var ratio := view / window_size
            var reported := DisplayServer.get_display_safe_area()
            if reported.size.x > 0 and reported.size.y > 0:
                var candidate := safe.intersection(Rect2((Vector2(reported.position) - window_position) * ratio, Vector2(reported.size) * ratio))
                if candidate.size.x > 0 and candidate.size.y > 0:
                    safe = candidate
    var usable := safe
    if OS.has_feature("mobile") and last_keyboard_height > 0 and is_instance_valid(keyboard_field) and keyboard_field.has_focus():
        var window_size := Vector2(DisplayServer.window_get_size())
        if window_size.y > 0.0:
            var window_position := DisplayServer.window_get_position()
            var screen := DisplayServer.window_get_current_screen()
            var screen_bottom := DisplayServer.screen_get_position(screen).y + DisplayServer.screen_get_size(screen).y
            var visible_height := clampf((screen_bottom - last_keyboard_height - window_position.y) * view.y / window_size.y, 0.0, view.y)
            var keyboard_safe := safe.intersection(Rect2(0.0, 0.0, view.x, visible_height))
            if keyboard_safe.has_area():
                usable = keyboard_safe
    _apply_layout(safe, usable)

func _apply_layout(safe: Rect2, usable := Rect2()) -> void:
    if not usable.has_area():
        usable = safe
    var factor := minf(safe.size.x / CANVAS.x, safe.size.y / CANVAS.y)
    if factor <= 0.0:
        return
    canvas.scale = Vector2.ONE * factor
    canvas.position = Vector2(safe.end.x - CANVAS.x * factor, safe.position.y + (safe.size.y - CANVAS.y * factor) * 0.5)
    # Extend both sides equally while keeping the cloth edge at the viewport edge.
    var view := get_viewport_rect().size
    var right_edge := (view.x - canvas.position.x) / factor
    cloth.position = Vector2(2.0 * CLOTH_CENTER_X - right_edge, -canvas.position.y / factor)
    cloth.size = Vector2(right_edge - cloth.position.x, view.y / factor)

    var keyboard_area := usable.grow(-8.0)
    var compact_join := page == "join" and usable.size.y < safe.size.y and keyboard_area.has_area()
    logo.visible = not compact_join
    if page == "join":
        var join_panel := host_field.get_parent() as Panel
        join_panel.position = LOBBY_PANEL.position
        join_panel.scale = Vector2.ONE
        if compact_join:
            var fit := keyboard_area.size / LOBBY_PANEL.size
            var panel_scale := minf(factor, minf(fit.x, fit.y))
            var panel_size := LOBBY_PANEL.size * panel_scale
            var left := clampf(join_panel.get_global_rect().get_center().x - panel_size.x * 0.5, keyboard_area.position.x, keyboard_area.end.x - panel_size.x)
            var top := keyboard_area.get_center().y - panel_size.y * 0.5
            join_panel.position = content.get_global_transform().affine_inverse() * Vector2(left, top)
            join_panel.scale = Vector2.ONE * (panel_scale / factor)

    if is_instance_valid(options_panel):
        options_shade.size = view
        var fit := usable.size * 0.94 / OPTIONS_SIZE
        var popup_scale := minf(factor, minf(fit.x, fit.y))
        options_panel.scale = Vector2.ONE * popup_scale
        options_panel.position = usable.get_center() - OPTIONS_SIZE * popup_scale * 0.5
    if is_instance_valid(party_chat):
        party_chat.apply_layout(safe)

func _label(text_value: String, rect: Rect2, font_size: int = 22, parent: Control = null) -> Label:
    var label := Label.new()
    label.text = text_value
    label.position = rect.position
    label.size = rect.size
    label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    label.add_theme_color_override("font_color", GOLD)
    label.add_theme_font_size_override("font_size", font_size)
    label.mouse_filter = Control.MOUSE_FILTER_IGNORE
    (parent if parent != null else content).add_child(label)
    return label

func _panel(rect: Rect2, skin: StyleBoxTexture, parent: Control = null) -> Panel:
    var panel := Panel.new()
    panel.position = rect.position
    panel.size = rect.size
    panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
    panel.add_theme_stylebox_override("panel", skin)
    (parent if parent != null else content).add_child(panel)
    return panel

func _button(caption: String, rect: Rect2, callback: Callable, parent: Control = null, skin_override: StyleBoxTexture = null) -> Button:
    var button := Button.new()
    preload("res://scripts/ui/ui_sound.gd").bind_button(button)
    button.name = caption.replace(" ", "")
    button.text = caption
    button.position = rect.position
    button.size = rect.size
    var base_skin := skin_override if skin_override != null else button_skin
    button.add_theme_font_size_override("font_size", 25)
    for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
        button.add_theme_color_override(state, GOLD)
    button.add_theme_color_override("font_disabled_color", Color("9e8974"))
    for state in ["normal", "hover", "pressed", "disabled"]:
        var skin := base_skin.duplicate() as StyleBoxTexture
        if state == "hover":
            skin.modulate_color = Color(1.15, 1.15, 1.15)
        elif state == "pressed":
            skin.modulate_color = Color(0.72, 0.72, 0.72)
        elif state == "disabled":
            skin.modulate_color = Color(0.52, 0.52, 0.52)
        button.add_theme_stylebox_override(state, skin)
    button.add_theme_stylebox_override("hover_pressed", button.get_theme_stylebox("pressed"))
    var focus := StyleBoxFlat.new()
    focus.draw_center = false
    focus.border_color = Color("ffe0a0")
    focus.set_border_width_all(2)
    focus.set_expand_margin_all(2)
    button.add_theme_stylebox_override("focus", focus)
    button.pressed.connect(callback)
    (parent if parent != null else content).add_child(button)
    return button

func show_page(next: String) -> void:
    if next == "options":
        if page == "options":
            return
        if page != "main":
            show_page("main")
        _open_options()
        return
    if page == "options":
        _close_options()
        if next == "main":
            return

    var was_browsing := page == "join"
    page = next
    if was_browsing and lan_session != null:
        lan_session.stop_discovery()
    keyboard_field = null
    lobby_seats.clear()
    lobby_start = null
    lobby_status = null
    lobby_chat_button = null
    if is_instance_valid(party_chat):
        party_chat.close_chat()
        remove_child(party_chat)
        party_chat.queue_free()
        party_chat = null
    join_button = null
    room_cards.clear()
    for child in content.get_children():
        content.remove_child(child)
        child.queue_free()
    match page:
        "main":
            _button("Singleplayer", Rect2(822, 216, 320, 62), func(): singleplayer_requested.emit())
            _button("Multiplayer", Rect2(822, 302, 320, 62), show_page.bind("multiplayer"))
            _button("Options", Rect2(822, 388, 320, 62), show_page.bind("options"))
            _button("Quit", Rect2(822, 474, 320, 62), func(): get_tree().quit())
        "multiplayer":
            _label("Multiplayer", Rect2(810, 192, 344, 55), 30)
            _button("Join", Rect2(822, 270, 320, 62), show_page.bind("join"))
            _button("Host", Rect2(822, 356, 320, 62), _host_room)
            _button("Back", Rect2(822, 442, 320, 62), show_page.bind("main"))
            _show_lobby_status(Rect2(733, 512, 498, 56), null)
        "join":
            _show_join()
        "host", "party":
            _show_party()
    _layout()

func _lobby_panel(node_name: String, title: String) -> Panel:
    if occupied_seat_skin == null:
        occupied_seat_skin = _skin("res://assets/ui/map_selection/details/GENERATE_MAP_DETAILS_SECTION_FRAME_V1.png", Rect2i(58, 43, 1187, 1120), Vector2i(256, 238), Vector2(16, 16))
        open_seat_skin = occupied_seat_skin.duplicate() as StyleBoxTexture
        open_seat_skin.modulate_color = Color(0.62, 0.59, 0.56)

    var panel := _panel(LOBBY_PANEL, panel_skin)
    panel.name = node_name
    _label(title, Rect2(32, 7, 450, 47), 30, panel).name = "Title"
    for y in [78, 337]:
        var rule := ColorRect.new()
        rule.position = Vector2(32, y)
        rule.size = Vector2(450, 1)
        rule.color = Color("805536")
        rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
        panel.add_child(rule)
    return panel

func _show_join() -> void:
    if lan_session != null and not lan_session.discovered_rooms_changed.is_connected(_update_discovered_rooms):
        lan_session.discovered_rooms_changed.connect(_update_discovered_rooms)
    var panel := _lobby_panel("JoinPanel", "Join Party")
    connecting = false
    var lan_badge := _panel(Rect2(376, 31, 106, 44), button_skin, panel)
    lan_badge.name = "LAN"
    _label("LAN", Rect2(Vector2.ZERO, lan_badge.size), 17, lan_badge).name = "Label"
    room_list = ScrollContainer.new()
    room_list.name = "RoomList"
    room_list.position = Vector2(32, 89)
    room_list.size = Vector2(450, 201)
    room_list.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    room_list.scroll_deadzone = 8
    room_list.follow_focus = true
    room_list.accessibility_name = "Available parties"
    panel.add_child(room_list)
    room_rows = VBoxContainer.new()
    room_rows.name = "Cards"
    room_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    room_rows.add_theme_constant_override("separation", 6)
    room_list.add_child(room_rows)
    room_message = _label("No local parties found", Rect2(38, 120, 438, 64), 19, panel)
    room_message.name = "RoomMessage"

    var field := LineEdit.new()
    field.name = "HostAddress"
    field.accessibility_name = "Host IPv4 address"
    field.placeholder_text = "Host IP address"
    field.text = join_address
    field.alignment = HORIZONTAL_ALIGNMENT_CENTER
    field.position = Vector2(32, 237)
    field.size = Vector2(324, 53)
    field.add_theme_font_size_override("font_size", 22)
    field.add_theme_color_override("font_color", GOLD)
    field.add_theme_stylebox_override("normal", field_skin)
    field.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_URL
    panel.add_child(field)
    host_field = field
    keyboard_field = field
    _bind_keyboard(field)
    field.text_changed.connect(func(value: String): join_address = value)
    field.text_submitted.connect(func(_value: String): _join_room())
    _show_lobby_status(Rect2(38, 292, 438, 43), panel)
    _button("Back", Rect2(32, 357, 150, 58), _leave_to_multiplayer, panel)
    enter_ip_button = _button("Enter IP", Rect2(332, 357, 150, 58), _toggle_manual_join, panel)
    enter_ip_button.add_theme_font_size_override("font_size", 21)
    join_button = _button("Join", Rect2(364, 237, 118, 53), _join_room, panel)
    _set_manual_join_visible(false)
    _refresh_discovery()

func _bind_keyboard(field: LineEdit) -> void:
    field.focus_entered.connect(_layout)
    field.focus_exited.connect(func():
        last_keyboard_height = 0
        _layout())

func _refresh_discovery() -> void:
    if lan_session == null:
        _update_discovered_rooms([])
        return
    lobby_status.text = lan_message
    if connecting:
        lan_session.stop_discovery()
    elif lan_session.start_discovery() != OK and lan_message.is_empty():
        lobby_status.text = "Discovery unavailable. Enter the host's IP to join."
    _update_discovered_rooms(lan_session.discovered_rooms())

func _toggle_manual_join() -> void:
    _set_manual_join_visible(not host_field.visible)
    if host_field.visible:
        host_field.grab_focus()
    else:
        enter_ip_button.grab_focus()

func _set_manual_join_visible(manual: bool) -> void:
    host_field.visible = manual
    join_button.visible = manual
    room_list.size.y = 140 if manual else 201
    enter_ip_button.text = "Hide IP" if manual else "Enter IP"

func _update_discovered_rooms(rooms: Array[Dictionary]) -> void:
    if page != "join":
        return
    var focused_card := get_viewport().gui_get_focus_owner() as Button
    var focused_index := focused_card.get_index() if focused_card != null and focused_card.get_parent() == room_rows else -1
    var active: Dictionary[String, bool] = {}
    if not connecting:
        for room in rooms:
            var endpoint: String = room.endpoint
            active[endpoint] = true
            if not room_cards.has(endpoint):
                room_cards[endpoint] = _create_room_card(room.address, room.port)
            _update_room_card(room_cards[endpoint], room)
    for endpoint in room_cards.keys():
        if not active.has(endpoint):
            var card := room_cards[endpoint]
            room_rows.remove_child(card)
            card.queue_free()
            room_cards.erase(endpoint)
    room_message.visible = active.is_empty() and not connecting
    if not connecting and focused_index >= 0 and (focused_card.get_parent() != room_rows or focused_card.disabled):
        var card_count := room_rows.get_child_count()
        for offset in card_count:
            var candidate := room_rows.get_child((focused_index + offset) % card_count) as Button
            if not candidate.disabled:
                candidate.grab_focus()
                return
        enter_ip_button.grab_focus()

func _create_room_card(address: String, port: int) -> Button:
    var card := _button("RoomCard", Rect2(0, 0, 420, 53), _join_endpoint.bind(address, port), room_rows, occupied_seat_skin)
    card.text = ""
    card.custom_minimum_size.y = 53
    var host_name := _label("", Rect2(17, 0, 250, 53), 21, card)
    host_name.name = "HostName"
    host_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
    host_name.clip_text = true
    host_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
    var dot := _label("●", Rect2(0, 0, 24, 53), 16, card)
    dot.name = "Latency"
    dot.mouse_filter = Control.MOUSE_FILTER_PASS
    var wifi := _connection_icon(card, Vector2(0, 14))
    wifi.name = "ConnectionType"
    wifi.accessibility_name = "LAN, local network"
    wifi.tooltip_text = "LAN (local network)"
    wifi.mouse_filter = Control.MOUSE_FILTER_PASS
    var seat_count := _label("", Rect2(0, 0, 57, 53), 20, card)
    seat_count.name = "SeatCount"
    var place_indicators := func():
        host_name.size.x = card.size.x - 154.0
        dot.position.x = card.size.x - 117.0
        wifi.position = Vector2(card.size.x - 89.0, 14)
        seat_count.position.x = card.size.x - 62.0
    card.resized.connect(place_indicators)
    place_indicators.call()
    return card

func _connection_icon(parent: Control, point: Vector2) -> Control:
    var icon := Control.new()
    icon.position = point
    icon.size = Vector2(28, 28)
    icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
    icon.draw.connect(func():
        for radius in [5.0, 9.5, 14.0]:
            icon.draw_arc(Vector2(14, 20), radius, -3.0 * PI / 4.0, -PI / 4.0, 12, GOLD, 1.8, true)
        icon.draw_circle(Vector2(14, 20), 1.65, GOLD, true, -1.0, true))
    parent.add_child(icon)
    return icon

func _update_room_card(card: Button, room: Dictionary) -> void:
    var host_name := SESSION.sanitize_player_name(room.name)
    var seats: int = room.seats
    var count := "%d/%d" % [seats, SESSION.MAX_PLAYERS]
    var dot: Label = card.get_node("Latency")
    var latency: int = room.latency_msec
    dot.add_theme_color_override("font_color", LATENCY.color(latency))
    dot.tooltip_text = "Round-trip latency: %s" % LATENCY.text(latency) if latency > 0 else "Round-trip latency unavailable"
    dot.accessibility_name = dot.tooltip_text
    card.get_node("HostName").text = host_name
    card.get_node("SeatCount").text = count
    card.disabled = seats >= SESSION.MAX_PLAYERS
    card.accessibility_name = "%s, LAN, %s seats, %s" % [host_name, count, dot.accessibility_name]

func _show_party() -> void:
    var host := page == "host"
    var panel := _lobby_panel("HostPanel" if host else "PartyPanel", "Party Lobby")
    if host:
        var addresses := PackedStringArray() if lan_session == null else PackedStringArray(lan_session.local_addresses())
        var address := "" if addresses.is_empty() else addresses[0]
        var address_picker: OptionButton
        if addresses.size() > 1:
            address_picker = OptionButton.new()
            address_picker.name = "HostAddress"
            address_picker.accessibility_name = "Host IPv4 address"
            address_picker.position = Vector2(61, 48)
            address_picker.size = Vector2(273, 26)
            address_picker.add_theme_font_size_override("font_size", 18)
            address_picker.add_theme_color_override("font_color", GOLD)
            address_picker.add_theme_stylebox_override("normal", field_skin)
            for item in addresses:
                address_picker.add_item(item)
            panel.add_child(address_picker)
        else:
            var connection := _label(address if not address.is_empty() else "Local IPv4 address unavailable", Rect2(32, 49, 328, 28), 18, panel)
            connection.accessibility_name = "Host IP address"
        var copy := _add_copy_button(panel, "Copy IP", func() -> String:
            return address_picker.get_item_text(address_picker.selected) if address_picker != null else address)
        copy.disabled = address.is_empty()
    else:
        _label("Waiting for the host to choose a map.", Rect2(32, 49, 450, 28), 18, panel)
    for i in range(4):
        var seat := _panel(Rect2(32 + (i % 2) * 232, 99 if i < 2 else 202, 218, 95), open_seat_skin, panel)
        seat.name = "Seat%d" % (i + 1)
        var badge := BADGES.create(i + 1, "P%d" % (i + 1), 16)
        badge.position = Vector2(70, 7)
        badge.size = Vector2(78, 29)
        seat.add_child(badge)
        var name_label := _label("", Rect2(12, 39, 194, 28), 21, seat)
        name_label.name = "PlayerName"
        name_label.clip_text = true
        name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
        var role := _label("", Rect2(12, 68, 194, 20), 15, seat)
        role.name = "Role"
        role.add_theme_color_override("font_color", Color("d9aa72"))
        lobby_seats.append(seat)

    var secondary := button_skin.duplicate() as StyleBoxTexture
    secondary.modulate_color = Color(0.78, 0.74, 0.7)
    var back := _button("Disband Party" if host else "Leave Party", Rect2(32, 357, 154 if host else 210, 58), _leave_to_multiplayer, panel, secondary)
    lobby_chat_button = _button("Chat", Rect2(201 if host else 272, 357, 112 if host else 210, 58), _open_party_chat, panel)
    back.focus_neighbor_right = back.get_path_to(lobby_chat_button)
    lobby_chat_button.focus_neighbor_left = lobby_chat_button.get_path_to(back)
    if host:
        back.add_theme_font_size_override("font_size", 20)
        lobby_start = _button("Choose Map", Rect2(328, 357, 154, 58), _open_map_list, panel)
        lobby_start.add_theme_font_size_override("font_size", 20)
        lobby_chat_button.focus_neighbor_right = lobby_chat_button.get_path_to(lobby_start)
        lobby_start.focus_neighbor_left = lobby_start.get_path_to(lobby_chat_button)
    if lan_session != null:
        party_chat = PARTY_CHAT.new()
        party_chat.name = "LanPartyChat"
        party_chat.z_index = 20
        party_chat.configure(lan_session, false)
        add_child(party_chat)
    _show_lobby_status(Rect2(38, 301, 438, 34), panel)
    _update_party(lan_session.snapshot if lan_session != null else {})

func _open_party_chat() -> void:
    if is_instance_valid(party_chat):
        party_chat.open_chat()

func _show_lobby_status(rect: Rect2, parent: Control) -> void:
    lobby_status = _label(lan_message, rect, 17, parent)
    lobby_status.name = "LANStatus"
    lobby_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

func _update_party(snapshot: Dictionary) -> void:
    var seats: Dictionary = {}
    var members: Array = snapshot.get("players", [])
    for member: Dictionary in members:
        seats[int(member.seat) + 1] = member
    for i in range(lobby_seats.size()):
        var seat := lobby_seats[i]
        var member: Dictionary = seats.get(i + 1, {})
        var occupied := not member.is_empty()
        var occupant := str(member.get("name", "Open"))
        var role := "Host" if occupied and i == 0 else ""
        seat.add_theme_stylebox_override("panel", occupied_seat_skin if occupied else open_seat_skin)
        seat.accessibility_name = "P%d, %s" % [i + 1, occupant] + (", Host" if role == "Host" else "")
        seat.get_node("PlayerName").text = occupant
        seat.get_node("Role").text = role
    if is_instance_valid(lobby_start):
        lobby_start.disabled = seats.size() < 2
    if is_instance_valid(lobby_chat_button):
        lobby_chat_button.disabled = lan_session == null or not lan_session.can_chat()
        if is_instance_valid(party_chat):
            party_chat.set_chat_available(not lobby_chat_button.disabled)
    if is_instance_valid(lobby_status):
        var message := str(snapshot.get("notice", ""))
        lobby_status.text = message if not message.is_empty() else ("Share the host IP to invite players." if page == "host" else "")

func _player_name() -> String:
    var settings := UI_SETTINGS.load_settings(settings_path)
    return SESSION.sanitize_player_name(str(settings.get_value("player", "name", "Player")))

func _host_room() -> void:
    if lan_session == null:
        return
    lan_message = ""
    lan_session.configure_identity(_player_name(), progress_path)
    if lan_session.host_room() == ERR_BUSY:
        _connection_failed("Already connected to a party.")

func _join_room() -> void:
    _join_endpoint(join_address, SESSION.DEFAULT_PORT)

func _join_endpoint(address: String, port: int) -> void:
    if lan_session == null or connecting:
        return
    keyboard_field.release_focus()
    lan_message = "Connecting…"
    lobby_status.text = lan_message
    _set_connecting(true)
    lan_session.configure_identity(_player_name())
    if lan_session.join_room(address, port) == ERR_BUSY:
        _connection_failed("Already connected to a party.")

func _set_connecting(active: bool) -> void:
    connecting = active
    join_button.disabled = active
    keyboard_field.editable = not active
    enter_ip_button.disabled = active
    _refresh_discovery()

func _leave_to_multiplayer() -> void:
    lan_message = ""
    show_page("multiplayer")
    if lan_session != null:
        lan_session.leave_room()

func _open_map_list() -> void:
    if lan_session != null:
        lan_session.start_map()

func _add_copy_button(panel: Panel, caption: String, value: Callable) -> Button:
    var copy := _button(caption, Rect2(370, 39, 112, 38), func(): pass, panel)
    copy.add_theme_font_size_override("font_size", 16)
    copy.pressed.connect(func():
        DisplayServer.clipboard_set(value.call())
        copy.text = "Copied"
        await get_tree().create_timer(1.5).timeout
        if is_instance_valid(copy): copy.text = caption)
    return copy

func _room_changed(snapshot: Dictionary) -> void:
    if snapshot.get("phase") == "lobby":
        var next := "host" if lan_session.is_host() else "party"
        if page != next:
            show_page(next)
        else:
            _update_party(snapshot)
    elif not bool(snapshot.get("connected", false)) and page in ["host", "party"]:
        lan_message = str(snapshot.get("notice", ""))
        show_page("multiplayer")
    elif is_instance_valid(party_chat):
        party_chat.set_chat_available(false)
        lobby_chat_button.disabled = true

func _connection_failed(message: String) -> void:
    lan_message = message
    if is_instance_valid(lobby_status):
        lobby_status.text = message
    if page == "join":
        _set_connecting(false)

func _open_options() -> void:
    var settings := UI_SETTINGS.load_settings(settings_path)
    Engine.max_fps = UI_SETTINGS.read_max_fps(settings)
    page = "options"
    for button in content.get_children():
        if button is Button:
            button.focus_mode = Control.FOCUS_NONE

    options_overlay = Control.new()
    options_overlay.name = "OptionsOverlay"
    options_overlay.z_index = 20
    options_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(options_overlay)

    options_shade = ColorRect.new()
    options_shade.name = "OptionsBackdrop"
    options_shade.mouse_filter = Control.MOUSE_FILTER_STOP
    var shader := Shader.new()
    shader.code = """
shader_type canvas_item;
uniform sampler2D screen_texture : hint_screen_texture, filter_linear_mipmap;

void fragment() {
    vec3 backdrop = textureLod(screen_texture, SCREEN_UV, 3.0).rgb;
    COLOR = vec4(backdrop * 0.48, 1.0);
}
"""
    var material := ShaderMaterial.new()
    material.shader = shader
    options_shade.material = material
    options_overlay.add_child(options_shade)

    options_panel = _panel(Rect2(Vector2.ZERO, OPTIONS_SIZE), panel_skin, options_overlay)
    options_panel.name = "OptionsPanel"
    options_panel.mouse_filter = Control.MOUSE_FILTER_STOP
    _label("Options", Rect2(32, 24, 696, 52), 32, options_panel)
    var close_button := _button("X", Rect2(679, 26, 50, 50), show_page.bind("main"), options_panel, close_skin)
    close_button.tooltip_text = "Close Options"
    for y in [95, 451]:
        var divider := ColorRect.new()
        divider.color = Color("835638")
        divider.position = Vector2(43, y)
        divider.size = Vector2(674, 1)
        divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
        options_panel.add_child(divider)

    var body := Control.new()
    body.name = "SettingsBody"
    body.position = Vector2(44, 113)
    body.size = Vector2(672, 325)
    body.mouse_filter = Control.MOUSE_FILTER_IGNORE
    options_panel.add_child(body)
    var focus_order: Array[Control] = [close_button]

    var track := _skin(ASSETS + "Shared/Slider/Slider Track Source.png", Rect2i(64, 274, 2044, 175), Vector2i(409, 35), Vector2(18, 11))
    var knob_image := (load(ASSETS + "Shared/Slider/Slider Handle Source.png") as Texture2D).get_image().get_region(Rect2i(320, 238, 672, 721))
    knob_image.resize(35, 39, Image.INTERPOLATE_LANCZOS)
    var knob := ImageTexture.create_from_image(knob_image)
    knob_image.adjust_bcs(1.8, 1.0, 1.0)
    var focused_knob := ImageTexture.create_from_image(knob_image)
    var captions: Array[String] = ["Music", "Sound", "Max Framerate", "HUD Opacity"]
    var audio_buses := ["Music", "SFX"]
    var width := 454.0
    for i in range(captions.size()):
        var is_framerate := i == 2
        var is_opacity := i == 3
        var y := 5 + i * 58
        var caption := "FPS %d" % Engine.max_fps if is_framerate else captions[i]
        var label_height := 25 if is_opacity else 44
        var label := _label(caption, Rect2(16, y, 160, label_height), 23, body)
        label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
        _panel(Rect2(186, y + 12, width, 20), track, body)
        var fill := ColorRect.new()
        fill.position = Vector2(203, y + 20)
        fill.color = Color("e5a34e")
        fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
        body.add_child(fill)

        var slider := HSlider.new()
        preload("res://scripts/ui/ui_sound.gd").bind_slider(slider)
        slider.accessibility_name = captions[i]
        slider.position = Vector2(186, y)
        slider.size = Vector2(width, 44)
        slider.add_theme_stylebox_override("slider", StyleBoxEmpty.new())
        slider.add_theme_stylebox_override("grabber_area", StyleBoxEmpty.new())
        slider.add_theme_stylebox_override("grabber_area_highlight", StyleBoxEmpty.new())
        slider.add_theme_icon_override("grabber", knob)
        slider.add_theme_icon_override("grabber_highlight", focused_knob)

        if is_framerate:
            slider.name = "MaxFramerateSlider"
            slider.min_value = UI_SETTINGS.MIN_FPS
            slider.max_value = UI_SETTINGS.MAX_FPS
            slider.step = 1
            slider.value = Engine.max_fps
            label.name = "MaxFramerateValue"
            slider.value_changed.connect(func(value: float):
                Engine.max_fps = roundi(value)
                label.text = "FPS %d" % Engine.max_fps
                if UI_SETTINGS.save_value(settings_path, "video", "max_fps", Engine.max_fps) != OK:
                    push_error("Unable to save max framerate"))
        elif is_opacity:
            slider.name = "HudOpacitySlider"
            slider.min_value = UI_SETTINGS.MIN_HUD_OPACITY
            slider.max_value = UI_SETTINGS.MAX_HUD_OPACITY
            slider.step = UI_SETTINGS.HUD_OPACITY_STEP
            slider.value = UI_SETTINGS.read_hud_opacity(settings)
            var readout := _label(UI_SETTINGS.format_percent(slider.value), Rect2(16, y + 25, 160, 19), 16, body)
            readout.name = "HudOpacityValue"
            readout.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
            slider.value_changed.connect(func(value: float):
                readout.text = UI_SETTINGS.format_percent(value)
                if UI_SETTINGS.save_value(settings_path, "ui", "hud_opacity", value) != OK:
                    push_error("Unable to save HUD opacity"))
        else:
            var bus: String = audio_buses[i]
            slider.name = bus + "Slider"
            slider.max_value = 1
            slider.step = 0.01
            slider.value = float(settings.get_value("audio", bus, 1.0))
            slider.value_changed.connect(func(value: float): _set_audio(bus, value))

        var fill_width := width - 34.0
        fill.size = Vector2(fill_width * slider.ratio, 4)
        slider.value_changed.connect(func(_value: float): fill.size.x = fill_width * slider.ratio)
        body.add_child(slider)
        focus_order.append(slider)

    var name_label := _label("Name", Rect2(16, 237, 170, 46), 23, body)
    name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
    var name_field := LineEdit.new()
    name_field.name = "PlayerName"
    name_field.position = Vector2(186, 237)
    name_field.size = Vector2(454, 46)
    name_field.text = _player_name()
    name_field.accessibility_name = "Player name"
    name_field.accessibility_description = PLAYER_NAME_HINT
    name_field.text_changed.connect(func(value: String):
        var cleaned := SESSION.sanitize_player_name(value, "")
        if cleaned != value:
            var caret := SESSION.sanitize_player_name(value.left(name_field.caret_column), "").length()
            name_field.text = cleaned
            name_field.caret_column = caret)
    name_field.alignment = HORIZONTAL_ALIGNMENT_CENTER
    name_field.add_theme_color_override("font_color", GOLD)
    name_field.add_theme_font_size_override("font_size", 22)
    name_field.add_theme_stylebox_override("normal", field_skin)
    body.add_child(name_field)
    keyboard_field = name_field
    name_field.focus_entered.connect(_layout)
    name_field.focus_exited.connect(func():
        last_keyboard_height = 0
        _layout())
    focus_order.append(name_field)
    var name_hint := _label(PLAYER_NAME_HINT, Rect2(186, 289, 454, 34), 17, body)
    var apply_settings := func():
        var value := SESSION.sanitize_player_name(name_field.text)
        if UI_SETTINGS.save_value(settings_path, "player", "name", value) != OK:
            name_hint.text = "Could not save settings."
            return
        show_page("main")
    focus_order.append(_button("Apply", Rect2(250, 478, 260, 60), apply_settings, options_panel))
    for i in range(focus_order.size()):
        var control := focus_order[i]
        control.focus_previous = control.get_path_to(focus_order[posmod(i - 1, focus_order.size())])
        control.focus_next = control.get_path_to(focus_order[(i + 1) % focus_order.size()])
        control.focus_neighbor_top = control.focus_previous
        control.focus_neighbor_bottom = control.focus_next
    _layout()
    close_button.grab_focus()

func _close_options() -> void:
    page = "main"
    keyboard_field = null
    last_keyboard_height = 0
    options_panel = null
    options_shade = null
    remove_child(options_overlay)
    options_overlay.queue_free()
    options_overlay = null
    for button in content.get_children():
        if button is Button:
            button.focus_mode = Control.FOCUS_ALL
    content.get_node("Options").grab_focus()
    _layout()

func _set_audio(bus: String, value: float, persist := true) -> void:
    var safe := clampf(value, 0.0, 1.0)
    var index := AudioServer.get_bus_index(bus)
    AudioServer.set_bus_volume_db(index, linear_to_db(maxf(safe, 0.00001)))
    AudioServer.set_bus_mute(index, safe <= 0.0)
    if persist and UI_SETTINGS.save_value(settings_path, "audio", bus, safe) != OK:
        push_error("Unable to save audio settings")
