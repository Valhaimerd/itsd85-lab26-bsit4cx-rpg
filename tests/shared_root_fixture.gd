extends SceneTree
func _initialize(): run.call_deferred()
func run():
    var enemy = load("res://scripts/rogue_test_enemy.gd").new()
    root.add_child(enemy)
    enemy.set_process(false)
    enemy.apply_root(2.0)
    var effect = enemy.root_fx
    assert(is_instance_valid(effect) and effect.sprite_frames.get_frame_count("default") == 8)
    enemy._process(1.0)
    enemy.apply_root(2.0)
    assert(is_equal_approx(enemy.root_left, 2.0) and enemy.root_fx == effect)
    enemy._process(2.0)
    assert(enemy.root_left == 0.0 and enemy.root_fx == null)
    enemy.apply_root(2.0)
    enemy.alive = false
    enemy._process(0.01)
    assert(enemy.root_fx == null)
    print("Shared root fixture refresh and cleanup passed")
    enemy.free()
    quit()
