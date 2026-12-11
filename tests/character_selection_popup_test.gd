extends SceneTree

func _initialize() -> void:
    run.call_deferred()

func run() -> void:
    root.get_node("UISound").name = "UnusedUISound"
    var scene = load("res://scenes/ui/character_selection/CharacterSelectionPreview.tscn").instantiate()
    scene.configure_players([1, 2], 1)
    root.add_child(scene)
    await process_frame
    scene._toggle_ready()
    scene._choose(1)
    assert(scene.popup_kind == "notice" and scene.popup_layer.visible)
    scene._dismiss_popup()
    scene.selection_state.choose(2, 1)
    assert(scene.badge_groups[1][1].visible)
    assert(scene.badge_groups[1][1].position.y == 4)
    scene.selection_state.set_ready(2, true)
    assert(scene.selection_state.phase == "loading")
    assert(scene.popup_kind == "loading" and scene.popup_layer.visible)
    scene._process(0.6)
    assert(scene.popup_text.text == "Loading.")
    var click := InputEventMouseButton.new()
    click.button_index = MOUSE_BUTTON_LEFT
    click.pressed = true
    scene.preview_outside_dismiss = false
    scene.popup_layer.get_node("Backdrop").gui_input.emit(click)
    assert(scene.popup_layer.visible)
    scene.preview_outside_dismiss = true
    scene.popup_layer.get_node("Backdrop").gui_input.emit(click)
    assert(not scene.popup_layer.visible and scene.selection_state.phase == "loading")
    scene._show_popup("loading", "Loading")
    scene.popup_action.pressed.emit()
    assert(scene.selection_state.phase == "selection")
    print("CHARACTER_SELECTION_POPUP_OK")
    quit()
