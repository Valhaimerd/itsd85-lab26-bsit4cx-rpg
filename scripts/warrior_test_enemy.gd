extends Area2D

signal defeated

const MAX_HEALTH := 1000000.0
var health := MAX_HEALTH
var slow_left := 0.0
var hits := 0
var alive := true
var show_placeholder := true
var display_name := "TEST ENEMY"
var label_vertical_offset := 0.0

func _ready() -> void:
    var collider := CollisionShape2D.new()
    var rectangle := RectangleShape2D.new()
    rectangle.size = Vector2(44, 80)
    collider.shape = rectangle
    collider.position = Vector2(0, -40)
    add_child(collider)
    queue_redraw()

func receive_test_hit(amount: float, apply_slow := false) -> bool:
    if not alive:
        return false
    hits += 1
    health = maxf(0.0, health - amount)
    if apply_slow:
        slow_left = 2.0
    if health <= 0.0:
        alive = false
        defeated.emit()
    queue_redraw()
    return true

func reset_fixture() -> void:
    health = MAX_HEALTH
    slow_left = 0.0
    hits = 0
    alive = true
    queue_redraw()

func _process(delta: float) -> void:
    if slow_left > 0.0:
        slow_left = maxf(0.0, slow_left - delta)
        queue_redraw()

func _draw() -> void:
    if not show_placeholder:
        return
    var color := Color("c76050") if alive else Color("515968")
    draw_rect(Rect2(-22, -80, 44, 80), color)
    var outline := Color("9bd7ff") if alive and slow_left > 0.0 else Color("f1c995")
    draw_rect(Rect2(-22, -80, 44, 80), outline, false, 2.0)
    draw_string(ThemeDB.fallback_font, Vector2(-100, -92 + label_vertical_offset), display_name if alive else "DEFEATED", HORIZONTAL_ALIGNMENT_CENTER, 200, 13, Color.WHITE)
    draw_string(ThemeDB.fallback_font, Vector2(-100, -108 + label_vertical_offset), "%d / %d" % [int(health), int(MAX_HEALTH)], HORIZONTAL_ALIGNMENT_CENTER, 200, 13, Color.WHITE)
