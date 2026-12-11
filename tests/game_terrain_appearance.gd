extends SceneTree
func _initialize(): run.call_deferred()
func run():
    var scene = load("res://scenes/qa/combat/GameTerrainQA.tscn").instantiate()
    scene.initial_class = 0
    root.add_child(scene)
    await process_frame
    for i in range(10):
        scene.select_monster(i)
        var manager = scene.monster_manager
        var mob = manager.monster_owner
        assert(manager.appearance_active and mob.appearance_locked)
        assert(mob.get_node("WolfHurtbox").collision_layer == 0)
        assert(not mob.receive_test_hit(10.0))
        manager.set_ai(true)
        assert(not mob.is_physics_processing())
        manager.set_ai(false)
        if i == 0:
            for frame in range(65): await physics_frame
            assert(manager.appearance_active, "appearance ended before 2 seconds")
            for frame in range(75): await physics_frame
        else: manager._finish_appearance()
        assert(not manager.appearance_active and mob.get_node("WolfHurtbox").collision_layer == 4)
        assert(not mob.is_physics_processing())
        assert(mob.receive_test_hit(1.0))
    scene.select_monster(10)
    var manager = scene.monster_manager
    var boss = manager.monster_owner
    assert(manager.appearance_active and boss.action == "awaken" and boss.damage_area.collision_layer == 0)
    assert(not boss.receive_test_hit(10.0))
    manager.set_ai(true)
    boss._on_finished()
    assert(boss.action == "rise")
    boss._on_finished()
    assert(boss.action == "settle")
    boss._on_finished()
    assert(not manager.appearance_active and boss.damage_area.collision_layer == 4)
    assert(manager.leshen_ai.enabled and boss.ai_active)
    print("Monster and Leshen appearance gates passed")
    scene.free()
    quit()
