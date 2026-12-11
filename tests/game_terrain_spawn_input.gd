extends SceneTree
func _initialize(): run.call_deferred()
func run():
    var scene = load("res://scenes/qa/combat/GameTerrainQA.tscn").instantiate()
    scene.initial_class = 0
    root.add_child(scene)
    await process_frame
    for i in range(8):
        scene.switch_class(i)
        await process_frame
        scene.active.body.global_position = Vector2(2100,432)
        var key := InputEventKey.new()
        key.pressed = true
        key.physical_keycode = KEY_1
        Input.parse_input_event(key)
        await process_frame
        await process_frame
        assert(scene.selected_monster == 0)
        assert(scene.active.body.global_position.distance_to(Vector2(1920,432)) < 5)
        assert(absf(scene.monster_manager.monster_owner.global_position.x - scene.active.body.global_position.x - 384.0) < 1.0)
        key.pressed = false
        Input.parse_input_event(key)
        await process_frame
    print("Monster selection input and spawn passed for eight classes")
    scene.free()
    quit()
