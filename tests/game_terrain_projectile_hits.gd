extends SceneTree
func _initialize(): run.call_deferred()
func run():
    var scene = load("res://scenes/qa/combat/GameTerrainQA.tscn").instantiate()
    scene.initial_class = 0
    root.add_child(scene)
    await process_frame
    for class_index in [0, 1, 2, 5, 6]:
        scene.switch_class(class_index)
        for monster_index in [0, 10]:
            scene.select_monster(monster_index)
            if is_instance_valid(scene.monster_manager.leshen_ai):
                for phase in range(3): scene.monster_manager.monster_owner._on_finished()
            else:
                scene.monster_manager._finish_appearance()
            await physics_frame
            await physics_frame
            var enemy = scene.monster_manager.monster_owner
            var center: Vector2 = enemy.global_position + Vector2(0, -21 if monster_index == 0 else -155)
            var shot
            var origin: Vector2 = center + Vector2(-130, 0)
            match class_index:
                0:
                    shot = load("res://scripts/warrior_test_projectile.gd").new()
                    scene.active.add_child(shot)
                    shot.launch(scene.active, origin, Vector2(600,0), 0.0)
                1:
                    shot = load("res://scripts/rogue_test_projectile.gd").new()
                    scene.active.add_child(shot)
                    shot.launch(scene.active, origin, Vector2(600,0), "dagger")
                2:
                    shot = load("res://scripts/archer_test_projectile.gd").new()
                    scene.active.add_child(shot)
                    shot.launch(scene.active, origin, Vector2(600,0), "basic")
                5:
                    shot = load("res://scripts/fire_test_effect.gd").new()
                    scene.active.add_child(shot)
                    shot.launch(scene.active, "fireball", origin, Vector2.RIGHT)
                6:
                    shot = load("res://scripts/frost_projectile.gd").new()
                    scene.active.add_child(shot)
                    shot.launch(scene.active, "icicle", 0, origin, Vector2.RIGHT, 0.0)
            var before: float = enemy.health
            for i in range(35): await physics_frame
            if not is_instance_valid(enemy) or enemy.health >= before:
                push_error("Projectile missed class %d monster %d health %s" % [class_index, monster_index, enemy.health]); quit(1); return
    print("Five class projectiles hit Wolf and Leshen")
    scene.free()
    quit()
