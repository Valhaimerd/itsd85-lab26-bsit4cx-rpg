extends SceneTree
func _initialize(): run.call_deferred()
func run():
    var scene = load("res://scenes/qa/combat/GameTerrainQA.tscn").instantiate()
    scene.initial_class = 0
    root.add_child(scene)
    await process_frame
    for i in [4, 6, 8]:
        scene.select_monster(i)
        var manager = scene.monster_manager
        var light = manager.monster_light
        assert(is_instance_valid(light) and light.shadow_enabled)
        assert(light.flicker == (i == 4))
        assert(light.color.is_equal_approx(Color("51efff") if i == 4 else (Color.WHITE if i == 6 else Color("ffe16a"))))
        for step in range(15): await physics_frame
        assert(light.energy > 0.0)
        assert(light.global_position.distance_to(manager.monster_owner.global_position + manager.monster_owner.get_meta("terrain_light_offset")) < 0.1)
        scene.switch_class(1 if scene.selected == 0 else 0)
        await physics_frame
        assert(is_instance_valid(light) and light.qa == scene.active)
    scene.select_monster(0)
    assert(not is_instance_valid(scene.monster_manager.monster_light))
    print("Monster light colors, follow and switching passed")
    scene.free()
    quit()
