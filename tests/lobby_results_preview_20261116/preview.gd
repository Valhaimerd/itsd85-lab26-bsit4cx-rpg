extends "res://tests/ui_flow_preview_20261116/preview.gd"

# Preview reuses approved assets and illustrative local data.
const OUTPUT := "res://tests/lobby_results_preview_20261116/"
var example_lobby: Button
var lobby_start: Button
var next_result: Button
var notice: Label
var mock_smoke := false

func _ready() -> void:
    super._ready()
    mock_smoke = OS.get_cmdline_user_args().has("--mock-smoke")
    smoking = mock_smoke
    show_view("join")
    if mock_smoke:
        test_preview.call_deferred()

func show_view(view: String) -> void:
    if view not in ["join", "lobby", "countdown", "results_clear", "results_fail"]:
        super.show_view(view)
        return
    current_view = view
    clear_canvas()
    notice = null
    example_lobby = null
    lobby_start = null
    next_result = null
    set_background("menu" if view in ["join", "lobby"] else "game")
    if view in ["results_clear", "results_fail"]:
        var backdrop := background_node.get_child(0) as TextureRect
        backdrop.texture = texture(ASSETS + "Main Menu/Forest/Menu Forest Base Source.png")
    if view in ["join", "lobby"]:
        background_node.compact_branding = true
        background_node._layout()
        for main_button in background_node.buttons:
            main_button.visible = false
        background_node.status.visible = false
    dim()
    match view:
        "join": join_preview()
        "lobby": lobby_preview()
        "countdown": countdown_preview()
        "results_clear": results_preview(true)
        "results_fail": results_preview(false)
    resize_canvas()

func join_preview() -> void:
    var p := make_panel(Vector2(735, 145), Vector2(465, 355), panel_style())
    label(p, "Lobbies", Vector2(0, 100), Vector2(1860, 150), 112, true)
    example_lobby = button(p, "Example Lobby    2 / 4", Vector2(130, 340), Vector2(1600, 270), func(): show_view("lobby"))
    var lobby_skin := style(ASSETS + "Shared/Lobby/Lobby Row Source.png", Rect2i(54, 227, 2064, 270), 110, 80)
    example_lobby.add_theme_stylebox_override("normal", lobby_skin)
    example_lobby.add_theme_stylebox_override("hover", lobby_skin)
    var lobby_pressed := lobby_skin.duplicate() as StyleBoxTexture
    lobby_pressed.modulate_color = Color(0.72, 0.72, 0.72)
    example_lobby.add_theme_stylebox_override("pressed", lobby_pressed)
    label(p, "Example only", Vector2(140, 700), Vector2(1500, 100), 72, true)
    button(p, "Back", Vector2(515, 1020), Vector2(830, 250), func(): show_view("menu"))
    var search_panel := make_panel(Vector2(735, 515), Vector2(465, 142), panel_style())
    label(search_panel, "Manual Search", Vector2(145, 70), Vector2(1500, 100), 82)
    search_field = make_field(search_panel, Vector2(145, 210), Vector2(1570, 210), "", "Enter lobby name")

func lobby_preview() -> void:
    var p := make_panel(Vector2(735, 145), Vector2(465, 515), panel_style())
    label(p, "Lobby", Vector2(0, 90), Vector2(1860, 150), 112, true)
    var entries := ["Example host", "Empty slot", "Empty slot", "Empty slot"]
    for i in range(entries.size()):
        var row := Panel.new()
        row.position = Vector2(130, 320 + i * 270)
        row.size = Vector2(1600, 215)
        row.add_theme_stylebox_override("panel", style(ASSETS + "Shared/Lobby/Lobby Row Source.png", Rect2i(54, 227, 2064, 270), 110, 80))
        p.add_child(row)
        var row_label := label(row, entries[i], Vector2(90, 45), Vector2(1420, 130), 86)
        row_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    button(p, "Disband", Vector2(130, 1510), Vector2(720, 240), func(): show_view("join"))
    lobby_start = button(p, "Start", Vector2(1010, 1510), Vector2(720, 240), func(): notice.text = "Map selection deferred")
    notice = label(p, "Example lobby", Vector2(80, 1840), Vector2(1700, 110), 72, true)

func countdown_preview() -> void:
    var p := make_panel(Vector2(485, 120), Vector2(310, 210), panel_style())
    label(p, "3", Vector2(0, 120), Vector2(1240, 560), 480, true)
    var mods := make_panel(Vector2(420, 360), Vector2(440, 170), panel_style())
    label(mods, "Modifiers", Vector2(0, 80), Vector2(1760, 120), 96, true)
    for i in range(3):
        var slot := Panel.new()
        slot.position = Vector2(260 + i * 430, 270)
        slot.size = Vector2(340, 260)
        slot.add_theme_stylebox_override("panel", button_style())
        mods.add_child(slot)

func results_preview(cleared: bool) -> void:
    var banner := TextureRect.new()
    banner.position = Vector2(302, 0)
    banner.size = Vector2(676, 700)
    banner.texture = texture(ASSETS + "Main Menu/Cloth/Menu Cloth Source.png")
    banner.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    banner.stretch_mode = TextureRect.STRETCH_SCALE
    banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
    canvas.add_child(banner)
    var p := make_panel(Vector2(350, 120), Vector2(580, 480), panel_style())
    label(p, "STAGE CLEARED" if cleared else "STAGE FAILED", Vector2(0, 140), Vector2(2320, 170), 128, true)
    button(p, "Retry", Vector2(410, 470), Vector2(1500, 250), func(): last_action = "retry_preview")
    next_result = button(p, "Next", Vector2(410, 830), Vector2(1500, 250), func(): last_action = "next_preview")
    if not cleared:
        next_result.disabled = true
        var disabled := button_style()
        disabled.modulate_color = Color(0.43, 0.43, 0.43, 1)
        next_result.add_theme_stylebox_override("disabled", disabled)
        next_result.add_theme_color_override("font_disabled_color", Color("ae9c87"))
    button(p, "Menu", Vector2(410, 1190), Vector2(1500, 250), func(): show_view("menu"))

func _input(event: InputEvent) -> void:
    if mock_smoke or not event is InputEventKey or not event.pressed or event.echo:
        return
    if get_viewport().gui_get_focus_owner() is LineEdit:
        return
    match event.keycode:
        KEY_5: show_view("join")
        KEY_6: show_view("lobby")
        KEY_7: show_view("countdown")
        KEY_8: show_view("results_clear")
        KEY_9: show_view("results_fail")
        _: super._input(event)

func mock_capture(name_value: String) -> bool:
    await RenderingServer.frame_post_draw
    var err := get_viewport().get_texture().get_image().save_png(OUTPUT + name_value + ".png")
    print("MOCK_CAPTURE ", name_value, " result=", err)
    return err == OK

func mock_fail(reason: String) -> void:
    push_error("LOBBY_RESULTS_CHECK failed: " + reason)
    get_tree().quit(1)

func test_preview() -> void:
    await get_tree().process_frame
    search_field.text = "Example search"
    if search_field.text != "Example search":
        mock_fail("search input"); return
    search_field.release_focus()
    if not await mock_capture("join_1280x720"):
        mock_fail("join capture"); return
    pointer_click(example_lobby)
    await get_tree().process_frame
    if current_view != "lobby":
        mock_fail("example lobby navigation"); return
    pointer_click(lobby_start)
    await get_tree().process_frame
    if notice.text != "Map selection deferred":
        mock_fail("deferred map message"); return
    if not await mock_capture("lobby_1280x720"):
        mock_fail("lobby capture"); return
    show_view("countdown")
    await get_tree().process_frame
    if not await mock_capture("countdown_1280x720"):
        mock_fail("countdown capture"); return
    show_view("results_clear")
    await get_tree().process_frame
    if next_result.disabled:
        mock_fail("clear example should show enabled Next"); return
    if not await mock_capture("results_clear_1280x720"):
        mock_fail("clear capture"); return
    show_view("results_fail")
    await get_tree().process_frame
    if not next_result.disabled:
        mock_fail("failure example should show disabled Next"); return
    if not await mock_capture("results_fail_1280x720"):
        mock_fail("failure capture"); return
    for size in [Vector2i(960, 540), Vector2i(1024, 768)]:
        DisplayServer.window_set_size(size)
        await get_tree().create_timer(0.4).timeout
        show_view("lobby")
        await get_tree().process_frame
        if not await mock_capture("lobby_%dx%d" % [size.x, size.y]):
            mock_fail("resized lobby capture"); return
        show_view("results_fail")
        await get_tree().process_frame
        if not await mock_capture("results_fail_%dx%d" % [size.x, size.y]):
            mock_fail("resized results capture"); return
    print("LOBBY_RESULTS_CHECK search=pass example_join=pass map_deferred=pass countdown_preview=pass clear_and_fail=pass")
    get_tree().quit(0)
