extends SceneTree

class SoundSpy extends Node:
    var count := 0
    func play_click() -> void:
        count += 1

func _initialize() -> void:
    run.call_deferred()

func run() -> void:
    var original_audio = root.get_node("UISound")
    assert(original_audio.player.bus == "SFX")
    paused = true
    assert(original_audio.can_process() and original_audio.player.can_process())
    original_audio.play_click()
    assert(original_audio.player.playing)
    paused = false
    root.remove_child(original_audio)
    var spy := SoundSpy.new()
    spy.name = "UISound"
    root.add_child(spy)
    var sound = load("res://scripts/ui/ui_sound.gd")
    var holder := Control.new()
    root.add_child(holder)
    var button := Button.new()
    sound.bind_button(button)
    holder.add_child(button)
    button.pressed.emit()
    assert(spy.count == 1)
    button.disabled = true
    button.pressed.emit()
    assert(spy.count == 1)
    var slider := HSlider.new()
    slider.size = Vector2(200, 40)
    sound.bind_slider(slider)
    holder.add_child(slider)
    slider.drag_ended.emit(false)
    assert(spy.count == 1)
    slider.drag_ended.emit(true)
    assert(spy.count == 2)
    # Send actual keyboard events through the viewport.
    slider.grab_focus()
    await process_frame
    var key := InputEventKey.new()
    key.keycode = KEY_RIGHT
    key.pressed = true
    root.push_input(key)
    key = InputEventKey.new()
    key.keycode = KEY_RIGHT
    key.pressed = false
    root.push_input(key)
    assert(spy.count == 3)
    holder.free()
    for path in ["res://scenes/ui/menu/MenuFlow.tscn", "res://scenes/ui/character_selection/CharacterSelectionPreview.tscn", "res://scenes/ui/map_selection/MapSelectionPreview.tscn", "res://scenes/ui/in_game/InGameOverlay.tscn", "res://scenes/ui/results/StageClearedPreview.tscn", "res://scenes/ui/results/StageFailedPreview.tscn"]:
        var scene = load(path).instantiate()
        root.add_child(scene)
        await process_frame
        var buttons: Array[Node] = scene.find_children("*", "Button", true, false)
        var found := false
        for item in buttons:
            if item is Button and not item.disabled and item.is_visible_in_tree():
                var before: int = spy.count
                item.pressed.emit()
                assert(spy.count == before + 1, "Expected one click in " + path)
                found = true
                break
        assert(found, "No enabled button in " + path)
        scene.free()
    spy.free()
    original_audio.free()
    print("UI_SOUND_OK")
    quit()



