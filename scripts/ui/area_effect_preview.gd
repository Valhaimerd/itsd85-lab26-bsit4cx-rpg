extends Node2D

const TERRAIN := preload("res://scripts/area_projectile_terrain.gd")
const LANDING_SAMPLE_SPACING := 4.0
const AREA_Z_INDEX := 3
const LANDING_Z_INDEX := 5

var radius := 0.0
var ring_color := Color(0.95, 0.76, 0.43, 0.75)
var landing_segments: Array[PackedVector2Array] = []

func _ready() -> void:
    var unlit := CanvasItemMaterial.new()
    unlit.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
    material = unlit
    z_index = AREA_Z_INDEX
    visible = false

func show_area(center: Vector2, area_radius: float) -> void:
    z_index = AREA_Z_INDEX
    global_position = center
    radius = area_radius
    landing_segments.clear()
    visible = true
    queue_redraw()

func show_landing_span(center: Vector2, half_width: float) -> void:
    # The stroke straddles the collision surface. Draw it over the terrain art.
    z_index = LANDING_Z_INDEX
    global_position = center
    radius = 0.0
    landing_segments.clear()
    var steps := maxi(1, ceili(half_width / LANDING_SAMPLE_SPACING))
    var spacing := half_width / steps
    var space := get_world_2d().direct_space_state
    var segment := PackedVector2Array()
    for index in range(-steps, steps + 1):
        var hit := TERRAIN.landing_surface(space, center + Vector2(index * spacing, 0))
        var point := to_local(hit.position) if not hit.is_empty() else Vector2.INF
        # Join slopes and break the line across drops and gaps.
        if segment.size() > 0 and absf(point.y - segment[-1].y) > spacing + 1.0:
            if segment.size() > 1:
                landing_segments.append(segment)
            segment = PackedVector2Array()
        if point != Vector2.INF:
            segment.append(point)
    if segment.size() > 1:
        landing_segments.append(segment)
    visible = not landing_segments.is_empty()
    queue_redraw()

func _draw() -> void:
    if radius > 0.0:
        draw_arc(Vector2.ZERO, radius, 0.0, TAU, 96, ring_color, 2.0, true)
    for segment in landing_segments:
        draw_polyline(segment, Color("593921"), 4.0, true)
        draw_polyline(segment, Color("f4c275"), 2.0, true)
