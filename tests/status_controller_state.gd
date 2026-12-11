extends SceneTree
func _initialize():
    var node = load("res://scripts/status_controller.gd").new()
    node.root_policy = "ignore"
    node.root_immunity_duration = 2.5
    assert(node.apply_status("root", 2.0))
    assert(not node.apply_status("root", 2.0))
    assert(node.movement_multiplier() == 0.0 and node.can_attack())
    node._physics_process(2.0)
    assert(not node.apply_status("root", 2.0))
    node._physics_process(2.5)
    assert(node.apply_status("root", 1.0))
    node.clear_all()
    node.immunities["freeze"] = true
    assert(not node.apply_status("freeze", 2.0))
    assert(node.apply_status("slow", 2.0, null, 0.5))
    assert(node.movement_multiplier() == 0.5)
    assert(node.apply_status("stun", 1.0) and not node.can_attack())
    node._physics_process(1.0)
    assert(node.can_attack() and node.movement_multiplier() == 0.5)
    node.free()
    print("Shared status state tests passed")
    quit()
