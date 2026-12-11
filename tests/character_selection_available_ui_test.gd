extends SceneTree

func _initialize() -> void:
    call_deferred("run")

func run() -> void:
    var scene = load("res://scenes/ui/character_selection/CharacterSelectionPreview.tscn").instantiate()
    scene.configure_available_classes([2, 5])
    root.add_child(scene)
    await process_frame
    assert(scene.selection_state.players[1].preview == 2)
    assert(scene.portraits[0].disabled)
    assert(not scene.portraits[2].disabled)
    assert(not scene.portraits[5].disabled)
    scene.free()
    var empty = load("res://scenes/ui/character_selection/CharacterSelectionPreview.tscn").instantiate()
    empty.configure_available_classes([])
    root.add_child(empty)
    await process_frame
    assert(empty.ready_button.disabled)
    assert(empty.selection_state.players[1].preview == -1)
    empty.free()
    print("CHARACTER_SELECTION_AVAILABLE_UI_OK")
    quit()
