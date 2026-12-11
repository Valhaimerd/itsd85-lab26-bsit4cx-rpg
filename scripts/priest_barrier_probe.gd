extends Node2D

var velocity := Vector2(-360, 0)
var hostile := false
var remaining := 2.5

func launch(center: Vector2, is_hostile: bool) -> void:
    hostile = is_hostile
    global_position = center + Vector2(360, -18 if hostile else 18)
    queue_redraw()

func _physics_process(delta: float) -> void:
    remaining -= delta
    if remaining <= 0.0:
        queue_free()
        return
    var destination := global_position + velocity * delta
    var query := PhysicsRayQueryParameters2D.create(global_position, destination, 1 | (8 if hostile else 0))
    if not get_world_2d().direct_space_state.intersect_ray(query).is_empty():
        queue_free()
    else:
        global_position = destination

func _draw() -> void:
    draw_circle(Vector2.ZERO, 6.0, Color("ec6960") if hostile else Color("a6e2f0"))
