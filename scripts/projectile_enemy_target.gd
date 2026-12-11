extends RefCounted

static func enemy_from_collider(collider: Object) -> Node:
    if not is_instance_valid(collider) or not collider is Node: return null
    var node := collider as Node
    if node.is_in_group("rogue_test_enemies"): return node
    var parent := node.get_parent()
    if parent and parent.is_in_group("rogue_test_enemies"): return parent
    return null
