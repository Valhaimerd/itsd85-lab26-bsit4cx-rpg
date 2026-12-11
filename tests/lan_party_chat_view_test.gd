extends SceneTree

const VIEW_PATH := "res://scripts/ui/lan_party_chat.gd"
const MENU := preload("res://scenes/ui/menu/MenuFlow.tscn")
var long_message := "[b]繁體中文 👋[/b] " + "A long party message with wrapping. ".repeat(5)

class ChatRoom extends Node:
    signal room_changed(snapshot: Dictionary)
    signal connection_failed(message: String)
    signal chat_entry_added(entry: Dictionary)
    signal chat_rejected(message: String)

    var snapshot := {"connected": true, "phase": "lobby", "players": []}
    var chat_history: Array[Dictionary] = []

    func can_chat() -> bool:
        return bool(snapshot.connected) and snapshot.phase in ["lobby", "playing"]

    func is_host() -> bool:
        return false

    func send_chat_message(message: String) -> bool:
        if message == "reject":
            chat_rejected.emit("Wait before sending again.")
            return false
        if message == "defer":
            chat_rejected.emit.call_deferred("Wait before sending again.")
            return true
        add_entry("message", message)
        return true

    func add_entry(kind: String, message: String, age: int = 0) -> void:
        var entry := {
            "kind": kind,
            "author": "TwelveLetter" if kind == "message" else "",
            "text": message,
            "received_msec": Time.get_ticks_msec() - age,
            "sequence": chat_history.size() + 1,
        }
        chat_history.append(entry)
        chat_entry_added.emit(entry)

func _initialize() -> void:
    run.call_deferred()

func run() -> void:
    if not ResourceLoader.exists(VIEW_PATH):
        push_error("LAN party has no shared chat view.")
        quit(1)
        return
    root.size = Vector2i(960, 540)
    root.get_node("UISound").name = "UnusedUISound"
    var room := ChatRoom.new()
    root.add_child(room)
    room.add_entry("message", "An older entry", 16000)
    var arena: Control = load(VIEW_PATH).new()
    arena.configure(room, true)
    root.add_child(arena)
    arena.set_chat_available(true)

    var safe := Rect2(18, 14, 716, 472)
    var occupied := [
        Rect2(22, 332, 230, 140), Rect2(369, 382, 58, 62),
        Rect2(431, 335, 285, 142), Rect2(30, 466, 50, 15),
    ]
    arena.apply_layout(safe, occupied)
    await process_frame
    var compact: Control = arena.get_node("CompactFeed")
    var launcher: Button = arena.get_node("Chat")
    assert(not compact.visible and launcher.visible, "Keep chat reachable after every compact row fades.")
    room.add_entry("system", "Damiw left the game", 13000)
    assert(compact.mouse_filter == Control.MOUSE_FILTER_IGNORE and compact.get_child_count() == 1)
    var departing: Label = compact.get_child(0)
    assert(departing.text == "Damiw left the game" and departing.modulate.a > 0.25 and departing.modulate.a < 0.75)
    assert(safe.encloses(compact.get_global_rect()) and safe.encloses(launcher.get_global_rect()))
    for obstacle: Rect2 in occupied:
        assert(not compact.get_global_rect().intersects(obstacle) and not launcher.get_global_rect().intersects(obstacle))
    for name_value: String in ["Jo", "Nolan", "Pierce"]:
        room.add_entry("system", "%s left the game" % name_value)
    assert(compact.get_child_count() == 3)
    assert(compact.get_child(0).text == "Pierce left the game")
    assert(compact.get_child(2).text == "Jo left the game")
    room.add_entry("message", long_message)
    await process_frame
    var compact_lines := 0
    for entry: Label in compact.get_children():
        compact_lines += entry.get_visible_line_count()
    assert(compact_lines == 3, "Show three wrapped lines of a long compact message.")

    await key(KEY_ENTER)
    assert(arena.is_chat_open())
    var panel: Panel = arena.get_node("HistoryPanel")
    var edit: LineEdit = arena.find_child("Message", true, false)
    assert(edit.has_focus() and safe.encloses(panel.get_global_rect()))
    edit.text = "Unsent arena draft"
    await click(edit.get_global_rect().get_center())
    assert(edit.has_focus(), "Clicking inside the message field must keep focus.")
    await click(safe.position + Vector2(3, 3))
    assert(not edit.has_focus(), "Clicking outside the arena message field must release focus.")
    assert(arena.is_chat_open() and edit.text == "Unsent arena draft")
    await click(edit.get_global_rect().get_center())
    assert(edit.has_focus(), "Clicking the message field again must restore focus.")
    for obstacle: Rect2 in occupied:
        assert(not panel.get_global_rect().intersects(obstacle))
    var history: VBoxContainer = arena.find_child("Entries", true, false)
    assert(history.get_child(0).text == "TwelveLetter: An older entry")
    assert(history.get_child(5).text == "TwelveLetter: " + long_message, "Markup-like Unicode must display literally.")
    edit.text = "reject"
    await key(KEY_ENTER)
    assert(edit.text == "reject" and arena.find_child("SendStatus", true, false).text == "Wait before sending again.")
    edit.text = "defer"
    await key(KEY_ENTER)
    assert(edit.text == "defer", "An async rejection should restore the draft.")
    edit.text = "Typed from chat"
    await key(KEY_ENTER)
    assert(edit.text.is_empty() and history.get_child(history.get_child_count() - 1).text.ends_with("Typed from chat"))
    for index in 12:
        room.add_entry("message", "History message %d" % index)
    await settle()
    var scroll: ScrollContainer = arena.find_child("Scroll", true, false)
    var bar := scroll.get_v_scroll_bar()
    assert(bar.value > 0 and is_equal_approx(bar.value + bar.page, bar.max_value))
    scroll.scroll_vertical = 22
    room.add_entry("system", "Cho left the game")
    await settle()
    assert(scroll.scroll_vertical == 22, "New entries move the view while reading older messages.")
    var unread: Button = arena.find_child("Unread", true, false)
    assert(unread.visible)
    unread.pressed.emit()
    await settle()
    assert(not unread.visible and is_equal_approx(bar.value + bar.page, bar.max_value))
    var keyboard_safe := Rect2(18, 14, 716, 185)
    arena.apply_layout(keyboard_safe, occupied)
    await settle()
    assert(keyboard_safe.encloses(edit.get_global_rect()))
    assert(keyboard_safe.encloses(arena.find_child("Send", true, false).get_global_rect()))
    await key(KEY_ESCAPE)
    assert(not arena.is_chat_open())
    await tap(1, launcher.get_global_rect().get_center())
    assert(arena.is_chat_open(), "The bubble should accept a non-primary touch.")

    arena.set_chat_available(false)
    await key(KEY_ENTER)
    assert(not arena.is_chat_open() and not launcher.visible)
    arena.free()

    var menu := MENU.instantiate()
    menu.initial_page = "party"
    menu.configure_lan(room)
    root.add_child(menu)
    var button: Button = menu.content.get_node("PartyPanel/Chat")
    assert(not button.disabled)
    button.pressed.emit()
    assert(menu.party_chat.is_chat_open())
    assert(menu.party_chat.find_child("Entries", true, false).get_child(0).text.ends_with("An older entry"))
    var lobby_edit := menu.party_chat.find_child("Message", true, false) as LineEdit
    assert(lobby_edit.has_focus())
    lobby_edit.text = "Unsent lobby draft"
    await tap(1, Vector2(3, 3))
    assert(not lobby_edit.has_focus(), "Tapping outside the lobby message field must release focus.")
    assert(menu.party_chat.is_chat_open() and lobby_edit.text == "Unsent lobby draft")
    await click(lobby_edit.get_global_rect().get_center())
    var send: Button = menu.party_chat.find_child("Send", true, false)
    await click(send.get_global_rect().get_center())
    assert(lobby_edit.text.is_empty() and room.chat_history.back().text == "Unsent lobby draft")
    await key(KEY_ESCAPE)
    assert(menu.page == "party" and not menu.party_chat.is_chat_open())
    menu.show_page("multiplayer")
    assert(not is_instance_valid(menu.party_chat))
    print("LAN_PARTY_CHAT_VIEW_OK")
    quit()

func key(code: Key) -> void:
    var event := InputEventKey.new()
    event.keycode = code
    event.pressed = true
    root.push_input(event, true)
    event = InputEventKey.new()
    event.keycode = code
    root.push_input(event, true)
    await process_frame

func settle() -> void:
    for frame in 3:
        await process_frame

func click(point: Vector2) -> void:
    for pressed: bool in [true, false]:
        var event := InputEventMouseButton.new()
        event.button_index = MOUSE_BUTTON_LEFT
        event.position = point
        event.pressed = pressed
        root.push_input(event, true)
    await process_frame

func tap(index: int, point: Vector2) -> void:
    for pressed: bool in [true, false]:
        var event := InputEventScreenTouch.new()
        event.index = index
        event.position = point
        event.pressed = pressed
        root.push_input(event, true)
    await process_frame


