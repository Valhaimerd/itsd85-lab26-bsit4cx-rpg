extends SceneTree

func _initialize() -> void:
    run.call_deferred()

func run() -> void:
    root.size = Vector2i(1584, 720)
    var scene = load("res://scenes/ui/menu/MenuFlow.tscn").instantiate()
    scene.configure_lan(root.get_node("LanSession"))
    scene.settings_path = "user://menu_adaptive_test_%d.cfg" % Time.get_ticks_usec()
    var settings := ConfigFile.new()
    settings.set_value("player", "name", "Ellowyn of the Ancient Forest and the Ember Watch")
    assert(settings.save(scene.settings_path) == OK)
    root.add_child(scene)
    await process_frame
    var cloth: TextureRect = scene.cloth
    assert(cloth.visible and is_instance_valid(cloth.texture))
    assert((cloth.texture as AtlasTexture).atlas.resource_path.ends_with("/GENERATE_MENU_VERTICAL_CLOTH_V1.png"))
    var banner_center := cloth.get_rect().get_center().x
    var buttons: Array[Button] = [
        scene.content.get_node("Singleplayer"),
        scene.content.get_node("Multiplayer"),
        scene.content.get_node("Options"),
        scene.content.get_node("Quit"),
    ]
    for i in range(1, buttons.size()):
        assert(buttons[i].position.x == buttons[0].position.x)
        assert(buttons[i].position.y > buttons[i - 1].position.y)
    var menu_background = scene.get_child(0)
    var background_size: Vector2 = menu_background.CANVAS * menu_background.art_root.scale
    assert(background_size.x >= root.size.x and background_size.y >= root.size.y)
    for bounds in [Rect2(0, 0, 1584, 720), Rect2(0, 0, 1280, 800), Rect2(45, 12, 1494, 690)]:
        scene._apply_layout(bounds)
        var cloth_rect := cloth.get_global_rect()
        assert(absf(cloth_rect.end.x - root.get_visible_rect().end.x) < 0.5)
        assert(absf(cloth_rect.position.y) < 0.5)
        assert(absf(cloth_rect.end.y - root.get_visible_rect().end.y) < 0.5)
        for button in buttons:
            var button_rect := button.get_global_rect()
            assert(bounds.grow(0.1).encloses(button_rect))
            assert(cloth_rect.encloses(button_rect))
            assert(absf(button_rect.get_center().x - cloth_rect.get_center().x) < 1.0)
        assert(absf(scene.logo.get_global_rect().get_center().x - cloth_rect.get_center().x) < 1.0)
        var canvas_rect := Rect2(scene.canvas.position, scene.canvas.size * scene.canvas.scale)
        if not bounds.grow(0.1).encloses(canvas_rect):
            push_error("Menu must remain within the safe area")
            quit(1)
            return
    scene.content.find_child("Multiplayer", false, false).pressed.emit()
    assert(scene.page == "multiplayer" and cloth.visible)
    scene.content.find_child("Host", false, false).pressed.emit()
    assert(scene.page == "host")
    var host_panel = scene.content.find_child("HostPanel", false, false)
    if host_panel == null:
        push_error("Host layout must expose its panel")
        quit(1)
        return
    assert(absf(scene.content.position.x + host_panel.get_rect().get_center().x - banner_center) < 0.5)
    var host_start: Button = host_panel.get_node("ChooseMap")
    var host_back: Button = host_panel.get_node("DisbandParty")
    assert(host_start.disabled)
    assert(absf((host_back.position.x + host_start.position.x + host_start.size.x) * 0.5 - host_panel.size.x * 0.5) < 1.0)
    var first_seat := host_panel.get_node("Seat1") as Panel
    var name_label := first_seat.get_node("PlayerName") as Label
    assert(name_label.text == "Ellowynofthe")
    assert(name_label.clip_text and name_label.text_overrun_behavior == TextServer.OVERRUN_TRIM_ELLIPSIS)
    for i in range(1, 5):
        var seat := host_panel.get_node("Seat%d" % i) as Panel
        assert(seat.size == first_seat.size)
        assert(Rect2(Vector2.ZERO, host_panel.size).encloses(seat.get_rect()))
    var safe := Rect2(45, 12, 1494, 690)
    scene._apply_layout(safe)
    assert(safe.encloses(host_panel.get_global_rect()))
    assert(safe.encloses(host_start.get_global_rect()))

    await process_frame
    host_back.pressed.emit()
    assert(scene.page == "multiplayer")
    await process_frame
    scene.content.get_node("Join").pressed.emit()
    var join_panel := scene.content.get_node("JoinPanel") as Panel
    var join_back := join_panel.get_node("Back") as Button
    assert(absf(scene.content.position.x + join_panel.get_rect().get_center().x - banner_center) < 0.5)
    for bounds in [safe, Rect2(24, 8, 910, 524), Rect2(24, 8, 910, 350)]:
        scene._apply_layout(bounds)
        assert(bounds.encloses(join_panel.get_global_rect()))
        assert(bounds.encloses(join_back.get_global_rect()))
        var enter_ip: Button = join_panel.get_node("EnterIP")
        assert(bounds.encloses(enter_ip.get_global_rect()))
        await process_frame
        enter_ip.pressed.emit()
        scene._apply_layout(bounds)
        var rooms: ScrollContainer = join_panel.get_node("RoomList")
        var address: LineEdit = join_panel.get_node("HostAddress")
        assert(bounds.encloses(address.get_global_rect()))
        var submit := join_panel.get_node("Join") as Button
        assert(submit.visible and bounds.encloses(submit.get_global_rect()))
        assert(bounds.encloses(join_back.get_global_rect()) and bounds.encloses(enter_ip.get_global_rect()))
        assert(not address.get_global_rect().intersects(submit.get_global_rect()))
        assert(not rooms.get_global_rect().intersects(address.get_global_rect()))
        await process_frame
        enter_ip.pressed.emit()
    join_panel.get_node("EnterIP").pressed.emit()
    var keyboard_safe := Rect2(safe.position, Vector2(safe.size.x, 350))
    scene._apply_layout(safe, keyboard_safe)
    assert(keyboard_safe.encloses(join_panel.get_global_rect()))
    assert(join_panel.get_global_rect().size.y >= keyboard_safe.size.y - 20.0)
    assert(keyboard_safe.encloses(join_back.get_global_rect()))
    assert(keyboard_safe.encloses(join_panel.get_node("Join").get_global_rect()))
    assert(not scene.logo.visible)
    scene._apply_layout(safe)
    assert(scene.logo.visible and join_panel.scale == Vector2.ONE)
    join_back.pressed.emit()
    assert(scene.page == "multiplayer")
    scene.show_page("options")
    assert(cloth.visible)
    assert(scene.options_panel.get_global_rect().get_center().distance_to(root.get_visible_rect().get_center()) < 1.0)
    assert(scene.options_panel.get_node("SettingsBody/PlayerName") is LineEdit)
    scene.options_panel.get_node("X").pressed.emit()
    assert(scene.page == "main" and cloth.visible)
    var sound: AudioStreamPlayer = root.get_node("UISound").player
    await create_timer(sound.stream.get_length() + 0.06).timeout
    assert(DirAccess.remove_absolute(ProjectSettings.globalize_path(scene.settings_path)) == OK)
    print("MENU_ADAPTIVE_OK")
    quit()
