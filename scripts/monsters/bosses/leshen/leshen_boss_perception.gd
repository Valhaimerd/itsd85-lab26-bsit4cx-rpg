extends RefCounted

const CELL := 128.0

static func overlaps(origin: Vector2, facing: int, target_bounds: Rect2) -> bool:
    var forward := Rect2(origin + Vector2(0.0 if facing > 0 else -7.0 * CELL, -3.5 * CELL), Vector2(7.0 * CELL, 7.0 * CELL))
    if forward.intersects(target_bounds, true): return true
    var nearest := Vector2(clampf(origin.x, target_bounds.position.x, target_bounds.end.x), clampf(origin.y, target_bounds.position.y, target_bounds.end.y))
    return origin.distance_squared_to(nearest) <= pow(2.0 * CELL, 2)

static func clear_line(observer: Node2D, point: Vector2) -> bool:
    var ray := PhysicsRayQueryParameters2D.create(observer.global_position + Vector2(0, -30), point, 1)
    var excluded: Array[RID] = []
    for i in range(16):
        ray.exclude = excluded
        var hit := observer.get_world_2d().direct_space_state.intersect_ray(ray)
        if hit.is_empty(): return true
        if not hit.collider.is_in_group("qa_drop_platform"): return false
        excluded.append(hit.rid)
    return false
