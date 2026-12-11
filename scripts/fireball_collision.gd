extends RefCounted

# The flight head is near (40, 32) in its 64-pixel native cell, drawn at 2x.
const HEAD_OFFSET := 16.0
const HEAD_RADIUS := 12.0

static func trace(space: PhysicsDirectSpaceState2D, origin: Vector2, next: Vector2, ignored: Array[RID]) -> Dictionary:
    var movement := next - origin
    if movement == Vector2.ZERO: return {}
    var direction := movement.normalized()
    var terrain_query := PhysicsRayQueryParameters2D.create(origin, next, 1, ignored)
    terrain_query.collide_with_areas = true
    var terrain_hit := space.intersect_ray(terrain_query)
    var head_origin := origin + direction * HEAD_OFFSET
    var head_shape := CircleShape2D.new()
    head_shape.radius = HEAD_RADIUS
    var enemy_query := PhysicsShapeQueryParameters2D.new()
    enemy_query.shape = head_shape
    enemy_query.transform = Transform2D(0.0, head_origin)
    enemy_query.collision_mask = 4
    enemy_query.collide_with_areas = true
    enemy_query.collide_with_bodies = true
    var enemy_fraction := INF
    if not space.intersect_shape(enemy_query, 1).is_empty():
        enemy_fraction = 0.0
    else:
        enemy_query.motion = movement
        var sweep := space.cast_motion(enemy_query)
        if sweep[1] < 1.0: enemy_fraction = sweep[1]
    if is_finite(enemy_fraction):
        var impact_position := head_origin + movement * enemy_fraction
        # Do not let the leading head bypass solid terrain.
        var blocking_query := PhysicsRayQueryParameters2D.create(origin, impact_position, 1, ignored)
        blocking_query.collide_with_areas = true
        var blocking_hit := space.intersect_ray(blocking_query)
        if not blocking_hit.is_empty(): return blocking_hit
        return {"position": impact_position, "normal": -direction}
    return terrain_hit
