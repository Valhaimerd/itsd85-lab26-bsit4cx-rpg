extends Node
var remaining := 0.0
var immunity := 0.0
var root_visual: AnimatedSprite2D
func apply_root(duration := 2.0) -> void:
    if immunity > 0 or remaining > 0: return
    remaining=duration
    root_visual = preload("res://scripts/shared_root_visual.gd").attach(get_parent().body)
func _physics_process(delta: float) -> void:
    if get_parent().mode != "alive":
        clear_root()
        immunity=0
        return
    immunity=maxf(0,immunity-delta)
    if remaining > 0:
        remaining=maxf(0,remaining-delta)
        if remaining == 0:
            clear_root()
            immunity=2.5
func clear_root() -> void:
    remaining=0
    if is_instance_valid(root_visual): root_visual.queue_free()
    root_visual=null
