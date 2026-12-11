extends Node2D

# Swipe configures this length from its unobstructed dash distance.
var length := 84.0
# Optional circular-sector boundary; other directional skills keep their arrow.
var cone_half_angle := 0.0

func _ready() -> void:
    var unlit := CanvasItemMaterial.new()
    unlit.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
    material = unlit
    z_index = -1
    modulate.a = 0.7
    visible = false

func _draw() -> void:
    if cone_half_angle > 0.0:
        var edge_color := Color(0.91, 0.72, 0.43, 0.65)
        var upper := Vector2.RIGHT.rotated(-cone_half_angle) * length
        var lower := Vector2.RIGHT.rotated(cone_half_angle) * length
        draw_line(Vector2.ZERO, upper, edge_color, 1.5, true)
        draw_line(Vector2.ZERO, lower, edge_color, 1.5, true)
        draw_arc(Vector2.ZERO, length, -cone_half_angle, cone_half_angle, 32, edge_color, 1.5, true)
    var shoulder := length - 28.0
    var bronze := PackedVector2Array([
        Vector2(0, -2), Vector2(shoulder, -3), Vector2(shoulder, -16),
        Vector2(length, 0), Vector2(shoulder, 16), Vector2(shoulder, 3), Vector2(0, 2)
    ])
    var gold := PackedVector2Array([
        Vector2(3, -0.5), Vector2(shoulder + 2, -1), Vector2(shoulder + 2, -12),
        Vector2(length - 5, 0), Vector2(shoulder + 2, 12), Vector2(shoulder + 2, 1), Vector2(3, 0.5)
    ])
    draw_colored_polygon(bronze, Color("593921"))
    draw_colored_polygon(gold, Color("e9b86d"))
