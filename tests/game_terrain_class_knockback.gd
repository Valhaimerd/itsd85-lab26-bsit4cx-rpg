extends SceneTree
const PUSH = preload("res://scripts/class_hit_knockback.gd")
func _initialize(): run.call_deferred()
func run():
    var scene = load("res://scenes/qa/combat/GameTerrainQA.tscn").instantiate()
    scene.initial_class = 0
    root.add_child(scene)
    await process_frame
    for index in [0,10]:
        scene.select_monster(index)
        var enemy = scene.monster_manager.monster_owner
        await physics_frame
        for distance in [2.0,6.0,7.0,8.0,15.0]:
            var start: float = enemy.global_position.x
            PUSH.push(enemy, 1.0, distance)
            for i in range(27): await physics_frame
            var moved: float = enemy.global_position.x - start
            var expected: float = 0.0 if index == 10 else distance * 2.0
            if absf(moved - expected) > 1.0:
                push_error("Knockback mismatch monster %d desired %s actual %s" % [index, expected, moved]); quit(1); return
    print("Wolf knockback distance and Leshen immunity passed")
    scene.free()
    quit()
