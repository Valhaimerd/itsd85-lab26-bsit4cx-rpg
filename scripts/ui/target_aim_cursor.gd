extends Node2D

var cursor_color := Color("f4c275")

func _ready() -> void:
    var unlit := CanvasItemMaterial.new()
    unlit.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
    material = unlit
    # Keep the cross above the ground-targeting stroke.
    z_index = 6
    visible = false

func show_at(point: Vector2, invalid: bool) -> void:
    global_position = point
    cursor_color = Color("d35d54") if invalid else Color("f4c275")
    visible = true
    queue_redraw()

func _draw() -> void:
    draw_line(Vector2(-9, 0), Vector2(9, 0), Color("593921"), 4.0)
    draw_line(Vector2(0, -9), Vector2(0, 9), Color("593921"), 4.0)
    draw_line(Vector2(-9, 0), Vector2(9, 0), cursor_color, 2.0)
    draw_line(Vector2(0, -9), Vector2(0, 9), cursor_color, 2.0)
