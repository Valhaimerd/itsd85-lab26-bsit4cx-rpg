extends Node2D

var max_health := 100.0
var start_health := 50.0
var health := start_health
var alive := true
var downed: bool:
    get:
        return not alive
var display_name := "Ally"
var oath_left := 0.0
var oath_fx: AnimatedSprite2D

func reset_fixture() -> void:
    health = start_health
    alive = true
    queue_redraw()

func revive_fixture() -> void:
    reset_fixture()

func receive_test_damage(amount: float) -> void:
    health = maxf(0.0, health - amount * (0.8 if oath_left > 0.0 else 1.0))
    alive = health > 0.0

func outgoing_test_damage(amount: float) -> float:
    return amount * preload("res://scripts/character_base_stats.gd").OATH_DAMAGE_MULTIPLIER if oath_left > 0.0 else amount

func _process(delta: float) -> void:
    oath_left = maxf(0.0, oath_left - delta)
    if oath_left == 0.0 and is_instance_valid(oath_fx):
        oath_fx.queue_free()
    queue_redraw()

func _draw() -> void:
    draw_rect(Rect2(-22, -80, 44, 80), Color("648aa0") if alive else Color("515968"))
    draw_rect(Rect2(-22, -80, 44, 80), Color("d6e4f1"), false, 2.0)
    draw_string(ThemeDB.fallback_font, Vector2(-65, -90), "%s  %.0f / %.0f" % [display_name, health, max_health],
        HORIZONTAL_ALIGNMENT_CENTER, 130, 13, Color.WHITE)
    if oath_left > 0.0:
        draw_string(ThemeDB.fallback_font, Vector2(-50, -108), "OATH %.1f" % oath_left, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color.WHITE)
