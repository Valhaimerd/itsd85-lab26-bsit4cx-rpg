extends SceneTree

const MAP := preload("res://scenes/ui/map_selection/MapSelectionPreview.tscn")
const MENU := preload("res://scenes/ui/menu/MenuFlow.tscn")
const CHARACTERS := preload("res://scenes/ui/character_selection/CharacterSelectionPreview.tscn")
const BIOMES := preload("res://scripts/biome_catalog.gd")

class RoomView extends Node:
    signal room_changed(snapshot: Dictionary)
    signal discovered_rooms_changed(rooms: Array[Dictionary])
    signal connection_failed(message: String)
    signal request_rejected(message: String)
    signal chat_entry_added(entry: Dictionary)
    signal chat_rejected(message: String)

    const CLASS_IDS := [&"warrior", &"rogue", &"archer", &"paladin", &"priest", &"fire_mage", &"frost_mage", &"arcane_mage"]
    var snapshot := {
        "connected": true, "phase": "lobby", "scenario": 0, "eligible": true, "forest_cleared": false, "max_tier": 0,
        "players": [
            {"seat": 0, "peer_id": 1, "name": "Host", "preview": 0, "locked": 0},
            {"seat": 2, "peer_id": 94, "name": "Guest", "preview": 5, "locked": -1},
        ],
    }
    var remaining := 45.0
    var requests: Array = []
    var host := false
    var chat_history: Array[Dictionary] = []

    func is_host() -> bool: return host
    func can_chat() -> bool: return snapshot.phase == "lobby"
    func local_peer_id() -> int: return 1 if host else 94
    func seconds_remaining() -> float: return remaining
    func request_open_map(map_id: StringName) -> void: requests.append(["map", map_id])
    func set_scenario(tier: int) -> void: requests.append(["scenario", tier])
    func confirm_map() -> void: requests.append(["confirm"])
    func back_map() -> void:
        requests.append(["back"])
        snapshot.phase = "map_list" if snapshot.phase == "map_details" else "lobby"
    func leave_room() -> void: requests.append(["leave"])
    func set_hovered_class(class_id: StringName) -> void: requests.append(["hover", class_id])
    func set_class_ready(class_id: StringName, ready: bool) -> void: requests.append(["ready", class_id, ready])

func _initialize() -> void:
    run.call_deferred()

func run() -> void:
    root.size = Vector2i(640, 360)
    root.get_node("UISound").name = "UnusedUISound"
    var room := RoomView.new()
    root.add_child(room)
    var menu := MENU.instantiate()
    menu.configure_lan(room)
    menu.initial_page = "party"
    root.add_child(menu)
    var lobby: Panel = menu.content.get_node("PartyPanel")
    assert(lobby.get_node("Seat2/PlayerName").text == "Open")
    assert(lobby.get_node("Seat2/Badge2/Text").text == "P2")
    assert(lobby.get_node("Seat3/PlayerName").text == "Guest")
    var lobby_badges: Array[StyleBox] = []
    for i in range(1, 5):
        var badge: Panel = lobby.get_node("Seat%d/Badge%d" % [i, i])
        assert(badge.get_node("Text").text == "P%d" % i)
        lobby_badges.append(badge.get_theme_stylebox("panel"))
    menu.free()

    room.snapshot.phase = "map_list"
    var map := MAP.instantiate()
    map.configure_lan(room)
    root.add_child(map)
    var map_card := map.find_child("AncientForest", true, false) as Button
    assert(map_card.disabled and map_card.focus_mode == Control.FOCUS_NONE, "Guest map cards must be read-only.")
    assert(map.find_child("ClearedBadge", true, false) == null)
    assert(map.biome_scroll.vertical_scroll_mode == ScrollContainer.SCROLL_MODE_DISABLED)
    assert(map.biome_scroll.get_v_scroll_bar().focus_mode == Control.FOCUS_NONE)
    map_card.pressed.emit()
    var wheel := InputEventMouseButton.new()
    wheel.position = map.biome_scroll.get_global_rect().get_center()
    wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN
    wheel.pressed = true
    root.push_input(wheel, true)
    var tap := InputEventScreenTouch.new()
    tap.position = map_card.get_global_rect().get_center()
    tap.pressed = true
    root.push_input(tap, true)
    var drag := InputEventScreenDrag.new()
    drag.position = tap.position + Vector2(0, -100)
    drag.relative = Vector2(0, -100)
    root.push_input(drag, true)
    tap.pressed = false
    root.push_input(tap, true)
    for action in ["ui_focus_next", "ui_down"]:
        var press := InputEventAction.new()
        press.action = action
        press.pressed = true
        root.push_input(press, true)
    var gamepad := InputEventJoypadButton.new()
    gamepad.button_index = JOY_BUTTON_DPAD_DOWN
    gamepad.pressed = true
    root.push_input(gamepad, true)
    gamepad.pressed = false
    root.push_input(gamepad, true)
    await process_frame
    assert(root.gui_get_focus_owner() != map_card and root.gui_get_focus_owner() != map.biome_scroll.get_v_scroll_bar())
    assert(room.requests.is_empty() and map.biome_scroll.scroll_vertical == 0)
    assert(map.page == "selection")
    room.snapshot.phase = "map_details"
    map.apply_lan_snapshot(room.snapshot)
    assert(map.page == "details")
    assert(not map.difficulty_slider.editable and map.details_card.get_node("Select").disabled)
    assert(map.details_card.get_node("Dark").disabled)
    room.snapshot = room.snapshot.duplicate(true)
    room.snapshot.forest_cleared = true
    room.snapshot.max_tier = 1
    map.apply_lan_snapshot(room.snapshot)
    assert(map.details_card.get_node("PitchBlack").disabled)
    assert(not map.details_card.get_node("Dark").disabled)
    map._snap_difficulty(1)
    map._select_map()
    assert(room.requests.is_empty() and map.difficulty_tier == 0)
    map.details_card.get_node("Dark").pressed.emit()
    assert(is_instance_valid(map.detail_overlay) and room.requests.is_empty() and map.difficulty_tier == 0)
    var difficulty_info: Control = map.detail_overlay
    room.snapshot.scenario = 1
    map.apply_lan_snapshot(room.snapshot)
    assert(map.detail_overlay == difficulty_info and map.difficulty_tier == 1,
        "Host difficulty updates must leave independent difficulty info open.")
    map._close_detail_popup()
    room.snapshot.scenario = 0
    map.apply_lan_snapshot(room.snapshot)
    var roster: ScrollContainer = map.details_card.get_node("Monsters/MonsterRoster")
    assert(roster.vertical_scroll_mode == ScrollContainer.SCROLL_MODE_AUTO)
    var portraits: GridContainer = roster.get_node("RosterCenter/RosterGrid")
    portraits.get_child(0).pressed.emit()
    assert(is_instance_valid(map.detail_overlay))
    map._close_detail_popup()
    var boss: Button = map.details_card.get_node("Boss/Leshen")
    boss.pressed.emit()
    assert(is_instance_valid(map.detail_overlay))
    room.snapshot.scenario = 1
    map.apply_lan_snapshot(room.snapshot)
    assert(map.difficulty_tier == 1 and int(map.difficulty_slider.value) == 1)
    assert(not is_instance_valid(map.detail_overlay))
    var expected := BIOMES.describe(BIOMES.get_entry(BIOMES.DEFAULT_ID), 1)
    assert(boss.get_meta("monster_profile") == expected.boss)
    assert(map.details_card.get_node("WaveCount").text == "%d waves" % expected.wave_count)
    assert(map.details_card.get_node("Monsters/MonsterRoster/RosterCenter/RosterGrid").get_child_count() == expected.monsters.size())
    await process_frame
    await process_frame
    var detail_wheel := InputEventMouseButton.new()
    detail_wheel.position = roster.get_global_rect().get_center()
    detail_wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN
    detail_wheel.pressed = true
    root.push_input(detail_wheel, true)
    await process_frame
    assert(roster.scroll_vertical > 0, "A guest can scroll an overflowing monster roster.")
    boss.pressed.emit()
    assert(is_instance_valid(map.detail_overlay))
    room.snapshot.phase = "map_list"
    map.apply_lan_snapshot(room.snapshot)
    assert(map.page == "selection" and not is_instance_valid(map.detail_overlay))
    assert(map.find_child("ClearedBadge", true, false) != null)
    map.free()

    room.host = true
    room.snapshot.phase = "map_details"
    map = MAP.instantiate()
    map.configure_lan(room)
    root.add_child(map)
    assert(map.find_child("LeaveParty", true, false) == null, "Host map details still display Leave Party.")
    map.find_child("Back", true, false).pressed.emit()
    assert(room.requests.pop_back() == ["back"] and room.snapshot.phase == "map_list")
    map.apply_lan_snapshot(room.snapshot)
    assert(map.find_child("LeaveParty", true, false) == null, "Host map list still displays Leave Party.")
    var host_card := map.find_child("AncientForest", true, false) as Button
    assert(not host_card.disabled and map.biome_scroll.vertical_scroll_mode == ScrollContainer.SCROLL_MODE_AUTO)
    await process_frame
    var host_wheel := InputEventMouseButton.new()
    host_wheel.position = map.biome_scroll.get_global_rect().get_center()
    host_wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN
    host_wheel.pressed = true
    root.push_input(host_wheel, true)
    await create_timer(0.24).timeout
    assert(map.biome_scroll.scroll_vertical > 0, "Host map list should scroll.")
    map.biome_scroll.scroll_vertical = 0
    host_card.pressed.emit()
    assert(room.requests.pop_back() == ["map", &"ancient_forest"])
    map.find_child("Back", true, false).pressed.emit()
    assert(room.requests.pop_back() == ["back"] and room.snapshot.phase == "lobby")
    map.free()

    room.snapshot.phase = "selecting"
    var selection := CHARACTERS.instantiate()
    selection.configure_lan(room)
    root.add_child(selection)
    assert(selection.back_button.text == "Back")
    assert(selection.detail_name.text == "Throw Weapon")
    selection.rows[2].pressed.emit()
    assert(selection.detail_name.text == "Berserker" and selection.detail_grid.get_child_count() > 0)
    selection.details_button.pressed.emit()
    assert(selection.popup_kind == "skill_details" and selection.skill_popup_title.text == "Berserker")
    selection.skill_popup_close.pressed.emit()
    assert(not selection.popup_layer.visible and selection.detail_name.text == "Berserker")
    selection.ready_button.pressed.emit()
    assert(room.requests.pop_back() == ["ready", &"warrior", false])
    for button: Button in selection.find_children("*", "Button", true, false):
        assert(button.text != "Leave Party", "Host character selection still displays Leave Party.")
    selection.free()
    room.host = false
    selection = CHARACTERS.instantiate()
    selection.configure_lan(room)
    root.add_child(selection)
    await process_frame
    assert(selection.back_button.text == "Leave Party")
    assert(selection.find_child("PartyStatus", true, false) == null)
    assert(selection.selected == 5 and selection.detail_name.text == "Fire Breath")
    var badge: Panel = selection.badge_groups[5][2]
    for i in range(4):
        assert(selection.badge_groups[5][i].get_theme_stylebox("panel") == lobby_badges[i])
    assert(badge.visible)
    assert(badge.get_node("Text").text == "P3" and not selection.badge_groups[5][1].visible)
    assert(selection.timer_label.text == "1/2 Ready · 45s")
    selection.portraits[1].pressed.emit()
    assert(room.requests.pop_back() == ["hover", &"rogue"])
    assert(selection.selected == 1 and selection.attribute_values[3].text == "6")
    selection.portraits[2].pressed.emit()
    assert(room.requests.pop_back() == ["hover", &"archer"])
    assert(selection.selected == 2 and badge.visible)
    selection.rows[1].pressed.emit()
    assert(selection.detail_name.text == "Barrage")
    assert(selection.detail_grid.get_child(0).get_node("Value").text == "12 / arrow")
    selection.ready_button.pressed.emit()
    assert(room.requests.pop_back() == ["ready", &"archer", true])
    selection.details_button.pressed.emit()
    assert(selection.popup_kind == "skill_details" and selection.skill_popup_title.text == "Barrage")
    room.remaining = 43.0
    selection._process(0.0)
    assert(selection.timer_label.text == "1/2 Ready · 43s")
    room.request_rejected.emit("That class is already locked by another player.")
    assert(selection.popup_kind == "notice" and selection.popup_layer.visible and not selection.skill_popup.visible)
    selection.popup_action.pressed.emit()
    selection.details_button.pressed.emit()
    assert(selection.popup_kind == "skill_details")
    room.snapshot.players[1].locked = 5
    room.snapshot.phase = "countdown"
    room.remaining = 5.0
    room.room_changed.emit(room.snapshot)
    assert(selection.countdown_layer.visible and selection.countdown_number.text == "5")
    assert(not selection.timer_plate.visible and not selection.popup_layer.visible and selection.details_button.disabled)
    assert(selection.ready_button.disabled and selection.portraits[2].disabled)
    assert(selection.back_button.visible and not selection.back_button.disabled)
    assert(badge.get_node("Text").text == "P3 READY")
    for seconds in [4.0, 3.0, 2.0, 1.0, 0.0]:
        room.remaining = seconds
        selection._update_lan_clock()
        assert(selection.countdown_number.text == str(int(seconds)))
    room.snapshot.phase = "loading"
    room.room_changed.emit(room.snapshot)
    assert(not selection.back_button.visible and selection.back_button.disabled)
    if not selection.countdown_layer.visible or selection.countdown_number.text != "0":
        push_error("The last countdown numeral must remain visible until Loading replaces selection.")
        quit(1)
        return
    selection.queue_free()
    room.queue_free()
    await process_frame
    print("LAN_SELECTION_FLOW_OK")
    quit()
