extends SceneTree
func _initialize(): run.call_deferred()
func run():
    var main = load("res://scenes/Main.tscn").instantiate()
    root.add_child(main)
    await process_frame
    assert(main.menu_audio.size() == 2)
    assert(is_equal_approx(main.menu_audio[0].volume_linear, 0.4))
    assert(is_equal_approx(main.menu_audio[1].volume_linear, 1.5))
    for player in main.menu_audio:
        assert(player.playing and player.stream.loop and player.bus == "Music")
    assert(main.menu.page == "main")
    var transition = root.get_node_or_null("HUDTransition")
    assert(transition != null, "Missing HUD transition")
    var outgoing = main.menu
    var button: Button = outgoing.content.get_node("Singleplayer")
    button.pressed.emit()
    button.pressed.emit()
    assert(transition.active and main.map == null and main.menu == outgoing)
    while main.map == null:
        await process_frame
    assert(transition.active and transition.blackout.color.a > 0.9)
    await transition.finished
    assert(not transition.active and not transition.blackout.visible)
    assert(transition.cue.bus == "SFX" and transition.cue.playing)
    assert(main.map.page == "selection" and not main.map.show_test_access)
    main.map.find_child("AncientForest", true, false).pressed.emit()
    assert(not transition.active and main.map.page == "details")
    main.map.find_child("Back", true, false).pressed.emit()
    assert(not transition.active and main.map.page == "selection")
    main.map._cancel_selection()
    await transition.finished
    assert(main.menu.page == "main")
    main.menu.show_page("multiplayer")
    main.menu.content.get_node("Join").pressed.emit()
    assert(main.menu.page == "join" and not transition.active and main.map == null)
    main.menu.content.get_node("JoinPanel/EnterIP").pressed.emit()
    main.menu.content.get_node("JoinPanel/Join").pressed.emit()
    assert(main.menu.lobby_status.text.contains("IPv4"))
    assert(not main.menu.join_button.disabled and not transition.active)
    for player in main.menu_audio:
        assert(player.playing)
    main.stop_menu_audio()
    for player in main.menu_audio:
        assert(not player.playing)
    root.get_node("UISound").player.stop()
    transition.cue.stop()
    await create_timer(0.25).timeout
    main.free()
    print("MAIN_FLOW_OK")
    quit()
