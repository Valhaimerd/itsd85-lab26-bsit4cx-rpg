extends RefCounted
## Actor eligibility and tie ordering shared by regular monsters and Leshen.

static func can_remember_actor(actor) -> bool:
    # A stored actor may have been freed between perception and an attack release.
    return (
        is_instance_valid(actor)
        and actor.mode == "alive" and actor.test_health > 0.0
        and is_instance_valid(actor.body) and is_instance_valid(actor.collision)
    )

static func can_detect_actor(actor) -> bool:
    return can_remember_actor(actor) and (not actor.has_method("is_targetable") or actor.is_targetable())

static func target_order(actor: Node) -> int:
    return int(actor.get_meta("monster_target_seat", actor.get_instance_id()))

static func nearest_pursuit_point(points: Array[Vector2], origin: Vector2, rejected: Array[Vector2] = []) -> Vector2:
    var closest := Vector2.INF
    var best_distance := INF
    for point in points:
        var distance := origin.distance_squared_to(point)
        if distance < best_distance and point not in rejected:
            closest = point
            best_distance = distance
    return closest
