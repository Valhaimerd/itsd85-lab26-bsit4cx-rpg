extends RefCounted

static func rectangles(target: Node2D, fallback: Rect2) -> Array[Rect2]:
    var area := target.get_node_or_null("WolfHurtbox") as Area2D
    if area == null:
        area = target.get_node_or_null("DamageArea") as Area2D
    if area == null:
        return [fallback]
    if not target.alive or target.appearance_locked:
        return []
    var result: Array[Rect2] = []
    for part in area.get_children():
        if not part is CollisionShape2D or part.disabled or not part.shape is RectangleShape2D:
            continue
        var size: Vector2 = part.shape.size
        result.append(part.global_transform * Rect2(-size * 0.5, size))
    return result

static func distance_to(target: Node2D, point: Vector2, fallback: Rect2) -> float:
    var nearest_squared := INF
    for rect in rectangles(target, fallback):
        nearest_squared = minf(nearest_squared, point.distance_squared_to(point.clamp(rect.position, rect.end)))
    return sqrt(nearest_squared)

static func overlaps(target: Node2D, attack: Rect2, fallback: Rect2, include_borders := false) -> bool:
    for rect in rectangles(target, fallback):
        if rect.intersects(attack, include_borders):
            return true
    return false

static func distance_to_segment(target: Node2D, start: Vector2, end: Vector2, fallback: Vector2) -> float:
    if start.is_equal_approx(end):
        return distance_to(target, start, Rect2(fallback, Vector2.ZERO))
    var nearest_squared := INF
    for rect in rectangles(target, Rect2(fallback, Vector2.ZERO)):
        if rect.has_point(start) or rect.has_point(end):
            return 0.0
        if not rect.has_area():
            var on_segment := Geometry2D.get_closest_point_to_segment(rect.position, start, end)
            nearest_squared = minf(nearest_squared, rect.position.distance_squared_to(on_segment))
            continue
        var corners := _corners(rect)
        for i in corners.size():
            var closest := Geometry2D.get_closest_points_between_segments(start, end, corners[i], corners[(i + 1) % corners.size()])
            nearest_squared = minf(nearest_squared, closest[0].distance_squared_to(closest[1]))
    return sqrt(nearest_squared)

static func overlaps_fan(rect: Rect2, origin: Vector2, direction: Vector2, reach: float, half_angle: float) -> bool:
    var nearest := origin.clamp(rect.position, rect.end) - origin
    if nearest.length_squared() > reach * reach:
        return false
    if nearest.is_zero_approx() or nearest.normalized().dot(direction) >= cos(half_angle):
        return true
    # If the nearest point is outside the fan, an intersecting rectangle crosses one of its two rays.
    var corners := _corners(rect)
    for angle in [-half_angle, half_angle]:
        var tip := origin + direction.rotated(angle) * reach
        for i in corners.size():
            if Geometry2D.segment_intersects_segment(origin, tip, corners[i], corners[(i + 1) % corners.size()]) != null:
                return true
    return false

static func _corners(rect: Rect2) -> PackedVector2Array:
    return PackedVector2Array([rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)])
