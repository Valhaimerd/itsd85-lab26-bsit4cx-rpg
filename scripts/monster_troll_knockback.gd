extends Node
var remaining := 0.0
var direction := 1.0
var distance := 153.6
func apply_push(sign_x: float, push_distance := 153.6) -> void:
    direction = sign_x
    distance = push_distance
    remaining = 0.4
func advance(delta: float) -> void:
    var actor = get_parent()
    if actor.mode != "alive": remaining = 0.0; return
    if remaining <= 0.0: return
    var before := remaining / 0.4
    var step := minf(delta, remaining)
    remaining -= step
    var after := remaining / 0.4
    var displacement := distance * (before * before - after * after)
    if actor.body.move_and_collide(Vector2(direction * displacement, 0)):
        remaining = 0.0
