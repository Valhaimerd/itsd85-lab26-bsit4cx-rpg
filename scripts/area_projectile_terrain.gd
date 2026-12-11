extends RefCounted

static func one_way_exclusions(root: Node) -> Array[RID]:
    if root.has_meta("projectile_terrain_root"):
        var terrain_root: WeakRef = root.get_meta("projectile_terrain_root")
        if is_instance_valid(terrain_root.get_ref()):
            root = terrain_root.get_ref()
    var excluded: Array[RID] = []
    for node in root.find_children("*", "StaticBody2D", true, false):
        for shape in node.get_children():
            if shape is CollisionShape2D and shape.one_way_collision and not shape.disabled:
                excluded.append(node.get_rid())
                break
    return excluded

# The QA arena uses rectangular platforms and obstacles. Keep tall obstacles solid.
static func is_overhead_platform(collider: Object, normal: Vector2) -> bool:
    if not collider is StaticBody2D or normal.y >= -0.7:
        return false
    for child in collider.get_children():
        if child is CollisionShape2D and not child.disabled:
            if child.one_way_collision:
                return true
            if child.shape is RectangleShape2D:
                var size: Vector2 = child.shape.size * child.global_scale.abs()
                return size.x >= size.y * 2.0
    return false
