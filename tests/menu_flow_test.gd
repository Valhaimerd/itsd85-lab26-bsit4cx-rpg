extends SceneTree

func _initialize() -> void:
    run.call_deferred()

func session_on(branch_name: String) -> Node:
    var branch := Node.new()
    branch.name = branch_name
    root.add_child(branch)
    set_multiplayer(SceneMultiplayer.new(), branch.get_path())
    var session: Node = load("res://scripts/multiplayer/lan_session.gd").new()
    session.name = "LanSession"
    branch.add_child(session)
    return session

func wait_until(predicate: Callable) -> bool:
    var deadline := Time.get_ticks_msec() + 2000
    while not predicate.call() and Time.get_ticks_msec() < deadline:
        await process_frame
    return predicate.call()

func run() -> void:
    var menu = load("res://scenes/ui/menu/MenuFlow.tscn").instantiate()
    var config_path := "user://menu_flow_%d.cfg" % OS.get_process_id()
    var settings := ConfigFile.new()
    settings.set_value("player", "name", " Nëtt?le 1234567890")
    assert(settings.save(config_path) == OK)
    var room := root.get_node("LanSession")
    var discovery_script := load("res://scripts/multiplayer/lan_discovery.gd")
    room._discovery = discovery_script.new(room.BUILD_REVISION, room.MAX_PLAYERS, 32000 + OS.get_process_id() % 8000)
    menu.settings_path = config_path
    menu.configure_lan(room)
    root.add_child(menu)
    current_scene = menu
    await process_frame
    assert(menu.page == "main")
    await click(menu.content.get_node("Multiplayer"))
    assert(menu.page == "multiplayer")
    await click(menu.content.get_node("Join"))
    assert(menu.page == "join")
    var join_panel: Panel = menu.content.get_node("JoinPanel")
    if not is_instance_valid(join_panel.get_node_or_null("Title")):
        push_error("Join Party title and room browser missing")
        quit(1)
        return
    assert(join_panel.get_node("Title").text == "Join Party")
    assert(join_panel.get_node("RoomList") is ScrollContainer)
    assert(not join_panel.get_node("HostAddress").visible)
    var lan_badge: Control = join_panel.get_node("LAN")
    assert(lan_badge.get_node("Label").text == "LAN")
    assert(lan_badge.focus_mode == Control.FOCUS_NONE and lan_badge.mouse_filter == Control.MOUSE_FILTER_IGNORE)
    for removed in ["Filter", "RoomCode", "Paste", "EnterCode"]:
        assert(not join_panel.has_node(removed))
    assert(room._discovery._browser_socket.is_bound())
    var empty_message: Label = join_panel.get_node("RoomMessage")
    assert(empty_message.visible and empty_message.text == "No local parties found")
    await click(join_panel.get_node("EnterIP"))
    assert(join_panel.get_node("HostAddress").visible)
    await click(menu.content.get_node("JoinPanel/Join"))
    assert(menu.lobby_status.text.contains("IPv4") and not menu.join_button.disabled)
    assert(room._discovery._browser_socket.is_bound())
    var host = session_on("MenuTestHost")
    var port := 21000 + OS.get_process_id() % 10000
    host.configure_identity("MenuHost")
    assert(host.host_room(port) == OK)
    host._discovery.stop_hosting()
    var discovered: Array[Dictionary] = [{
        "endpoint": "127.0.0.1:%d" % port, "address": "127.0.0.1", "port": port, "name": "MenuHost",
        "seats": 4, "latency_msec": 200,
    }]
    await click(join_panel.get_node("EnterIP"))
    menu._update_discovered_rooms(discovered)
    await process_frame
    var card: Button = menu.room_rows.get_child(0)
    assert(not empty_message.visible)
    assert(card.disabled and card.get_node("HostName").text == "MenuHost")
    assert(card.get_node("SeatCount").text == "4/4")
    assert(card.get_node("Latency").accessibility_name.contains("200 ms"))
    assert(card.get_node("ConnectionType").accessibility_name.contains("LAN"))
    var peers := []
    for index in 3:
        var peer := session_on("MenuTestPeer%d" % index)
        assert(peer.join_room("127.0.0.1", port) == OK)
        peers.append(peer)
    assert(await wait_until(func(): return host.snapshot.players.size() == 4))
    discovered[0].seats = 3
    menu._update_discovered_rooms(discovered)
    assert(not card.disabled and menu.room_rows.get_child_count() == 1)
    var other_room: Dictionary = discovered[0].duplicate()
    other_room.endpoint = "127.0.0.1:%d" % (port + 2)
    other_room.port = port + 2
    var both_rooms: Array[Dictionary] = [discovered[0], other_room]
    menu._update_discovered_rooms(both_rooms)
    var other_card: Button = menu.room_rows.get_child(1)
    card.grab_focus()
    discovered[0].seats = 4
    menu._update_discovered_rooms(both_rooms)
    assert(other_card.has_focus())
    menu._update_discovered_rooms(discovered)
    assert(join_panel.get_node("EnterIP").has_focus())
    discovered[0].seats = 3
    menu._update_discovered_rooms(discovered)
    var wifi: Control = card.get_node("ConnectionType")
    await click_at(wifi.get_global_rect().get_center())
    assert(await wait_until(func(): return menu.lobby_status.text.contains("party is full")))
    assert(menu.page == "join" and room._discovery._browser_socket.is_bound())
    for peer: Node in peers:
        peer.leave_room()
    assert(await wait_until(func(): return host.snapshot.players.size() == 1))
    discovered[0].seats = 1
    discovered[0].latency_msec = 0
    menu._update_discovered_rooms(discovered)
    card = menu.room_rows.get_child(0)
    assert(card.get_node("Latency").accessibility_name.contains("unavailable"))
    await process_frame
    card.grab_focus()
    await ui_accept()
    assert(await wait_until(func(): return menu.page == "party"))
    assert(not room._discovery._browser_socket.is_bound())
    await click(menu.content.get_node("PartyPanel/LeaveParty"))
    assert(await wait_until(func(): return host.snapshot.players.size() == 1))
    await click(menu.content.get_node("Join"))
    menu._update_discovered_rooms(discovered)
    await process_frame
    await click(menu.room_rows.get_child(0))
    assert(await wait_until(func(): return menu.page == "party"))
    host.leave_room()
    assert(await wait_until(func(): return menu.page == "multiplayer"))
    assert(menu.lobby_status.text in ["The host ended this room.", "The host disconnected."])
    await click(menu.content.get_node("Join"))
    await click(menu.content.get_node("JoinPanel/Back"))
    assert(not room._discovery._browser_socket.is_bound())
    assert(menu.page == "multiplayer")
    if host.host_room(room.DEFAULT_PORT) != OK:
        push_error("Could not start the host for manual IPv4 verification")
        quit(1)
        return
    await click(menu.content.get_node("Join"))
    await click(menu.content.get_node("JoinPanel/EnterIP"))
    menu.host_field.text = "127.0.0.1"
    menu.host_field.text_changed.emit(menu.host_field.text)
    await click(menu.content.get_node("JoinPanel/Join"))
    assert(await wait_until(func(): return menu.page == "party"))
    await click(menu.content.get_node("PartyPanel/LeaveParty"))
    assert(await wait_until(func(): return host.snapshot.players.size() == 1))
    host.leave_room()
    await click(menu.content.get_node("Host"))
    assert(menu.page == "host")
    var host_panel: Panel = menu.content.get_node("HostPanel")
    assert(host_panel.get_node("Seat1/PlayerName").text == "Nttle1234567")
    assert(host_panel.get_node("Seat1/Role").text == "Host")
    for seat in range(2, 5):
        var vacant: Panel = host_panel.get_node("Seat%d" % seat)
        assert(vacant.get_node("PlayerName").text == "Open")
        assert(vacant.get_node("Badge%d/Text" % seat).text == "P%d" % seat)
        assert(vacant.accessibility_name == "P%d, Open" % seat)
    assert(host_panel.get_node("ChooseMap").disabled)
    await click(host_panel.get_node("DisbandParty"))
    assert(menu.page == "multiplayer")
    await click(menu.content.get_node("Host"))
    assert(menu.page == "host")
    await click(menu.content.get_node("HostPanel/DisbandParty"))
    assert(menu.page == "multiplayer")
    await click(menu.content.get_node("Back"))
    assert(menu.page == "main")
    await click(menu.content.get_node("Options"))
    var name_field: LineEdit = menu.options_panel.get_node("SettingsBody/PlayerName")
    assert(name_field.text == "Nttle1234567" and name_field.accessibility_description == "Up to 12 letters or digits")
    name_field.grab_focus()
    name_field.clear()
    for character in "a-b9":
        for pressed in [true, false]:
            var event := InputEventKey.new()
            event.keycode = OS.find_keycode_from_string(character.to_upper())
            event.unicode = character.unicode_at(0)
            event.pressed = pressed
            root.push_input(event, true)
        await process_frame
    assert(name_field.text == "ab9", name_field.text)
    name_field.text = "a-b9!01234567890123"
    name_field.caret_column = name_field.text.length()
    name_field.text_changed.emit(name_field.text)
    assert(name_field.text == "ab9012345678" and name_field.caret_column == 12)
    name_field.text = ""
    await click(menu.options_panel.get_node("Apply"))
    assert(settings.load(config_path) == OK and settings.get_value("player", "name") == "Player")
    assert(DirAccess.remove_absolute(ProjectSettings.globalize_path(config_path)) == OK)
    root.get_node("UISound").player.stop()
    await create_timer(0.25).timeout
    print("MENU_FLOW_OK")
    menu.queue_free()
    await process_frame
    quit()

func click(button: Button) -> void:
    await click_at(button.get_global_rect().get_center())

func click_at(position: Vector2) -> void:
    var event := InputEventMouseButton.new()
    event.button_index = MOUSE_BUTTON_LEFT
    event.position = position
    event.pressed = true
    root.push_input(event, true)
    event = InputEventMouseButton.new()
    event.button_index = MOUSE_BUTTON_LEFT
    event.position = position
    event.pressed = false
    root.push_input(event, true)
    assert(not root.get_node("HUDTransition").active, "Menu subnavigation started a HUD transition")
    await process_frame

func ui_accept() -> void:
    var event := InputEventKey.new()
    event.keycode = KEY_SPACE
    event.pressed = true
    root.push_input(event, true)
    event = InputEventKey.new()
    event.keycode = KEY_SPACE
    event.pressed = false
    root.push_input(event, true)
    await process_frame
