extends SceneTree
func _initialize(): run.call_deferred()
func run():
    var scene = load("res://scenes/qa/combat/GameTerrainQA.tscn").instantiate()
    scene.initial_class = 0
    root.add_child(scene)
    await process_frame
    for index in [0, 5]:
        scene.switch_class(index)
        var plants = scene.active.get_node("ForestPlants")
        for plant in plants.get_children():
            var expected := 1.4 if "mushrooms" in plant.texture.resource_path else 2.1
            assert(is_equal_approx(plant.scale.x, expected))
            assert(is_equal_approx(plant.position.y + plant.texture.get_height() * plant.scale.y, 438.0))
        scene.switch_class(index)
        assert(is_equal_approx(plants.get_child(0).scale.x, 2.1))
    print("Plant scale and ground anchors passed")
    scene.free()
    quit()
