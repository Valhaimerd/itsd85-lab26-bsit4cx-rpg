extends RefCounted

const LANDING_CLEARANCE := 2.0
const LANDING_DEPTH := 600.0

static func landing_surface(space: PhysicsDirectSpaceState2D, point: Vector2) -> Dictionary:
    var start := point + Vector2.UP * LANDING_CLEARANCE
    var query := PhysicsRayQueryParameters2D.create(start, point + Vector2.DOWN * LANDING_DEPTH, 1)
    query.hit_from_inside = true
    var hit := space.intersect_ray(query)
    if not hit.is_empty() and hit.normal == Vector2.ZERO:
        # A column inside a raised ledge must resolve its top before descending.
        query.from = point + Vector2.UP * LANDING_DEPTH
        hit = space.intersect_ray(query)
        query.hit_from_inside = false
        while not hit.is_empty() and hit.position.y < start.y and _is_one_way_surface(hit):
            query.from = hit.position + Vector2.DOWN * 0.05
            hit = space.intersect_ray(query)
    return hit if not hit.is_empty() and hit.normal.y < -0.1 else {}

static func _is_one_way_surface(hit: Dictionary) -> bool:
    var body := hit.collider as CollisionObject2D
    if body == null:
        return false
    var shape := body.shape_owner_get_owner(body.shape_find_owner(hit.shape))
    return (shape is CollisionShape2D or shape is CollisionPolygon2D) and shape.one_way_collision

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
