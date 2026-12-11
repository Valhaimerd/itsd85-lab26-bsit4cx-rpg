extends Node2D

var radius := 0.0
var ring_color := Color(0.95, 0.76, 0.43, 0.75)

func _ready() -> void:
    var unlit := CanvasItemMaterial.new()
    unlit.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
    material = unlit
    z_index = 3
    visible = false

func show_area(center: Vector2, area_radius: float) -> void:
    global_position = center
    radius = area_radius
    visible = true
    queue_redraw()

func _draw() -> void:
    if radius > 0.0:
        draw_arc(Vector2.ZERO, radius, 0.0, TAU, 96, ring_color, 2.0, true)
