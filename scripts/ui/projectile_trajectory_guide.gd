extends Node2D

# QA prediction uses the same fixed-step motion and collision rules as the projectiles.
var points := PackedVector2Array()
var impact_position := Vector2.ZERO
var impact_found := false
var path_length := 0.0
var line_width := 2.0

func _ready() -> void:
    var unlit := CanvasItemMaterial.new()
    unlit.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
    material = unlit
    z_index = -1
    modulate.a = 0.7
    visible = false

func show_segment(origin: Vector2, endpoint: Vector2, has_impact: bool) -> void:
    global_position = origin
    points = PackedVector2Array([Vector2.ZERO, endpoint - origin])
    impact_found = has_impact
    impact_position = endpoint
    path_length = origin.distance_to(endpoint)
    show()
    queue_redraw()

func update_trajectory(space: PhysicsDirectSpaceState2D, origin: Vector2, velocity: Vector2, gravity: float, lifetime: float, step: float, exclude: Array[RID] = [], collision_mask: int = 1 | 4, enemy_limit: int = 1, collision_trace: Callable = Callable(), distance_limit := INF) -> void:
    global_position = origin
    points = PackedVector2Array([Vector2.ZERO])
    impact_found = false
    path_length = 0.0
    var position_world := origin
    var remaining := lifetime
    var dt := maxf(step, 0.001)
    var ignored: Array[RID] = exclude.duplicate()
    var enemies := 0
    while remaining > dt and path_length < distance_limit - 0.001:
        remaining -= dt
        velocity.y += gravity * dt
        var next := position_world + (velocity * dt).limit_length(distance_limit - path_length)
        var hit: Dictionary
        if collision_trace.is_valid():
            hit = collision_trace.call(space, position_world, next, ignored)
        else:
            var query := PhysicsRayQueryParameters2D.create(position_world, next, collision_mask, ignored)
            query.collide_with_areas = true
            hit = space.intersect_ray(query)
        if not hit.is_empty():
            next = hit.position
            if enemy_limit > 1 and is_instance_valid(hit.get("collider")) and hit.collider.is_in_group("rogue_test_enemies"):
                enemies += 1
                if enemies < enemy_limit:
                    ignored.append(hit.collider.get_rid())
                else:
                    impact_found = true
            else:
                impact_found = true
        path_length += position_world.distance_to(next)
        points.append(next - origin)
        position_world = next
        if impact_found:
            break
    impact_position = position_world
    queue_redraw()

func _draw() -> void:
    if points.size() < 2:
        return
    draw_polyline(points, Color("593921"), line_width + 2.0, true)
    draw_polyline(points, Color("e9b86d"), line_width, true)
    var tip := points[points.size() - 1]
    var tangent := (tip - points[points.size() - 2]).normalized()
    if tangent == Vector2.ZERO:
        return
    var back := tip - tangent * 14.0
    var side := Vector2(-tangent.y, tangent.x) * 7.0
    draw_colored_polygon(PackedVector2Array([tip, back + side, back - side]), Color("e9b86d"))
    if impact_found:
        draw_arc(tip, 5.0, 0.0, TAU, 16, Color("f4d598"), 1.5, true)
