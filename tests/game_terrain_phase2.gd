extends SceneTree
func _initialize(): run.call_deferred()
func run():
    var scene = load("res://scenes/qa/combat/GameTerrainQA.tscn").instantiate()
    scene.initial_class = 0
    root.add_child(scene)
    await process_frame
    for i in range(11):
        scene.select_monster(i)
        await physics_frame
        assert(is_instance_valid(scene.monster_manager.monster_owner))
        assert(scene.selected_monster == i)
        assert(scene.active.get_node("EncounterQA").boss_mode == (i == 10))
        scene.monster_manager.set_ai(true)
        for step in range(4): await physics_frame
        scene.monster_manager.set_ai(false)
    scene.switch_class(1)
    assert(scene.monster_manager.monster_owner.target == scene.active)
    print("Game terrain monster selection passed")
    scene.free()
    quit()
