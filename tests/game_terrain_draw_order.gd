extends SceneTree
func _initialize(): run.call_deferred()
func run():
    var scene = load("res://scenes/qa/combat/GameTerrainQA.tscn").instantiate()
    scene.initial_class = 0
    root.add_child(scene)
    await process_frame
    for class_index in [0,5]:
        scene.switch_class(class_index)
        scene.select_monster(10)
        var player = scene.active
        var monster = scene.monster_manager.monster_owner
        var shot = load("res://scripts/warrior_test_projectile.gd").new()
        player.add_child(shot)
        assert(monster.z_index < player.body.z_index)
        assert(player.body.z_index < shot.z_index)
        assert(shot.z_index < player.get_node("ForestPlants").z_index)
        assert(player.get_node("ForestPlants").z_index < player.get_node("TerrainVisuals").z_index)
        assert(player.get_node("PerceptionOverlay").z_index > player.get_node("TerrainVisuals").z_index)
        shot.free()
    print("Game terrain world draw order passed")
    scene.free()
    quit()
