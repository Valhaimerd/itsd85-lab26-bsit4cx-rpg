extends Node2D

var qa: Node2D
var target: WeakRef
var velocity := Vector2.ZERO
var lifetime := 2.0

func launch(owner_qa: Node2D, origin: Vector2, recipient: Node2D, initial_direction: Vector2) -> void:
    qa = owner_qa
    target = weakref(recipient)
    global_position = origin
    velocity = initial_direction.normalized() * 550.0
    var visual: AnimatedSprite2D = qa._make_effect("missiles_missile_flight")
    visual.scale *= 1.5
    add_child(visual)
    visual.play("missiles_missile_flight")

func _physics_process(delta: float) -> void:
    lifetime -= delta
    if lifetime <= 0.0 or not is_instance_valid(qa):
        queue_free()
        return
    var recipient = target.get_ref()
    if is_instance_valid(recipient) and recipient.alive:
        var desired: Vector2 = (recipient.global_position + Vector2(0, -40) - global_position).normalized() * 550.0
        velocity = velocity.move_toward(desired, 1200.0 * delta).normalized() * 550.0
    var end := global_position + velocity * delta
    var query := PhysicsRayQueryParameters2D.create(global_position, end, 1 | 4)
    query.collide_with_areas = true
    query.hit_from_inside = true
    var hit := get_world_2d().direct_space_state.intersect_ray(query)
    if hit.is_empty():
        global_position = end
        return
    qa._play_effect_at("missiles_missile_impact", hit.position)
    qa._missile_impact_sound(hit.position)
    var enemy = preload("res://scripts/projectile_enemy_target.gd").enemy_from_collider(hit.collider)
    if enemy:
        qa._arcane_hit(enemy, 4.0, velocity.x)
    queue_free()
