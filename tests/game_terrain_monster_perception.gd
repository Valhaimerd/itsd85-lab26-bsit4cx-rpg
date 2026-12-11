extends SceneTree
const PERCEPTION = preload("res://scripts/terrain_perception.gd")
func _initialize(): run.call_deferred()
func run():
    var scene = load("res://scenes/qa/combat/GameTerrainQA.tscn").instantiate()
    scene.initial_class = 0
    root.add_child(scene)
    await physics_frame
    for index in [0, 10]:
        scene.select_monster(index)
        var actor = scene.monster_manager.monster_owner
        await physics_frame
        PERCEPTION.update(scene.active, scene.active.body, 1, 1.0)
        assert(actor.modulate.a > 0.9, "Monster should appear in front")
        var wall := StaticBody2D.new()
        wall.collision_layer = 1 << 19
        var wall_shape := CollisionShape2D.new()
        var rectangle := RectangleShape2D.new()
        rectangle.size = Vector2(20, 300)
        wall_shape.shape = rectangle
        wall.add_child(wall_shape)
        scene.add_child(wall)
        wall.global_position = Vector2(2110, 340)
        await physics_frame
        PERCEPTION.update(scene.active, scene.active.body, 1, 1.0)
        assert(actor.modulate.a < 0.1, "Solid terrain must hide monster")
        wall.free()
        await physics_frame
        PERCEPTION.update(scene.active, scene.active.body, 1, 1.0)
        PERCEPTION.update(scene.active, scene.active.body, -1, 1.0)
        assert(actor.modulate.a < 0.1, "Monster should fade behind")
        scene.switch_class(1 if index == 0 else 0)
        PERCEPTION.update(scene.active, scene.active.body, 1, 1.0)
        assert(actor.modulate.a > 0.9, "Monster must stay registered after class change")
    print("Monster perception facing and class switch passed")
    scene.free()
    quit()


