extends SceneTree

func _initialize() -> void:
    run.call_deferred()

func run() -> void:
    var view = load("res://scenes/ui/loading/LoadingPreview.tscn").instantiate()
    view.runtime_mode = true
    if not "party_mode" in view:
        push_error("Loading has no party mode")
        quit(1)
        return
    view.party_mode = true
    root.add_child(view)
    view.set_party([
        {"seat": 0, "name": "Host", "load": "Ready"},
        {"seat": 2, "name": "Guest", "load": "Loading"},
    ])
    view.set_load_progress(0.6)
    await process_frame
    assert(view.find_children("*", "Button", true, false).is_empty())
    assert(not view.has_signal("cancel_requested"))
    var back := InputEventAction.new()
    back.action = &"ui_cancel"
    back.pressed = true
    root.push_input(back)
    assert(view.is_visible_in_tree() and view.progress.value == 0.6)
    assert(view.party_status.text.contains("P1 Host · Ready"))
    assert(view.party_status.text.contains("P3 Guest · Loading"))
    assert(view.progress.show_percentage)
    assert(Rect2(Vector2.ZERO, view.size).encloses(view.panel.get_rect()))
    view.free()
    print("LAN_LOADING_VIEW_OK")
    quit()
