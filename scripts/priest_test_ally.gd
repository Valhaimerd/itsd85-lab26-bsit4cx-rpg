extends Area2D

var max_health := 100.0
var start_health := 50.0
var health := start_health
var alive := true
var downed: bool:
    get:
        return not alive
var display_name := "Ally"
var shield_hp := 0.0
var shield_stacks := 0
var shield_left := 0.0
var shield_fx: AnimatedSprite2D

func reset_fixture() -> void:
    health = start_health
    alive = true
    queue_redraw()

func revive_fixture() -> void:
    reset_fixture()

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
    var shield_label := "  +%.0f shield" % shield_hp if shield_hp > 0.0 else ""
    draw_string(ThemeDB.fallback_font, Vector2(-80, -90), "%s  %.0f / %.0f%s" % [display_name, health, max_health, shield_label],
        HORIZONTAL_ALIGNMENT_CENTER, 160, 13, Color.WHITE)
