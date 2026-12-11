extends SceneTree
func _initialize(): run.call_deferred()
func run():
    var scene = load("res://scenes/qa/combat/GameTerrainQA.tscn").instantiate()
    scene.initial_class = 0
    root.add_child(scene)
    await process_frame
    assert(not scene.ai_enabled and scene.selected_monster == -1)
    for i in range(8):
        scene.switch_class(i)
        await process_frame
        assert(scene.selected == i)
        assert(not scene.active.get_node("TestEnemy").visible)
        assert(not scene.active.get_node("TestAlly").visible)
    var key = InputEventKey.new()
    key.pressed = true
    key.physical_keycode = KEY_MINUS
    scene._input(key)
    await process_frame
    assert(scene.selected_monster == 10)
    key.physical_keycode = KEY_F
    scene._input(key)
    assert(scene.ai_enabled)
    print("Game Terrain phase 1 passed")
    scene.free()
    quit()
