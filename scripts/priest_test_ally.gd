extends Area2D

var health := 50.0
var alive := true
var shield_hp := 0.0
var shield_stacks := 0
var shield_left := 0.0
var focus_stacks := 0
var focus_left := 0.0
var shield_fx: AnimatedSprite2D

func _ready() -> void:
    collision_layer = 16
    collision_mask = 0
    var shape := CollisionShape2D.new()
    var box := RectangleShape2D.new()
    box.size = Vector2(44, 80)
    shape.shape = box
    shape.position = Vector2(0, -40)
    add_child(shape)

func _draw() -> void:
    draw_rect(Rect2(-22, -80, 44, 80), Color("648aa0") if alive else Color("515968"))
    draw_rect(Rect2(-22, -80, 44, 80), Color("d6e4f1"), false, 2.0)
    draw_string(ThemeDB.fallback_font, Vector2(-67, -90), "ALLY HP %.0f SH %.0f" % [health, shield_hp], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color.WHITE)
