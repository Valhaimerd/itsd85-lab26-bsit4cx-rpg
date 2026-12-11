extends "res://scripts/terrain_effect_light.gd"

var flicker := false

func _physics_process(delta: float) -> void:
    super._physics_process(delta)
    if flicker:
        energy *= 1.0 + 0.12 * sin(pulse_elapsed * 11.0) + 0.05 * sin(pulse_elapsed * 19.0)
