extends RefCounted

# Legacy route for the old arena layout; coordinates are map-specific.
static func run(actor: CharacterBody2D, delta: float) -> bool:
    var barrier = actor.detour_wall.get_ref()
    if not is_instance_valid(barrier) or barrier.is_queued_for_deletion() or barrier.get_parent().is_queued_for_deletion():
        actor.detour_wall = null
        actor.route.clear()
        actor.route_target = Vector2(INF, INF)
        return false
    var right: bool = actor.detour_side > 0.0
    var points := [Vector2(1664 if right else 1088,512), Vector2(1664 if right else 1088,384), Vector2(1490 if right else 1200,256), Vector2(1344,128), Vector2(1200 if right else 1490,256), Vector2(1088 if right else 1664,384), Vector2(1088 if right else 1664,512)]
    if actor.detour_stage >= points.size():
        actor.detour_wall = null
        actor.route.clear()
        actor.route_target = Vector2(INF, INF)
        return false
    var destination: Vector2 = points[actor.detour_stage]
    if absf(actor.global_position.x-destination.x) < 60 and absf(actor.global_position.y-destination.y) < 30:
        actor.detour_stage += 1
        actor.route.clear()
        actor.route_target = Vector2(INF, INF)
        actor.velocity.x = 0.0
        return true
    if actor._follow_route(delta, destination): return true
    var direction := signf(destination.x - actor.global_position.x)
    if absf(destination.y-actor.global_position.y)<60 and direction != 0 and actor._ground_ahead(direction):
        actor.velocity.x = direction * actor.move_speed
        actor.facing = direction
        actor.sprite.flip_h = direction < 0
        actor._animation("move")
    else:
        actor.velocity.x = 0.0
        actor._animation("idle")
    return true

