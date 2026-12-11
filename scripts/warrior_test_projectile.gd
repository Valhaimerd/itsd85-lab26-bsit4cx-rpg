extends Node2D

signal impacted(at: Vector2)

const FLIGHT_GRAVITY := 500.0
const FLIGHT_LIFETIME := 2.5

var qa: Node
var velocity := Vector2.ZERO
var power := 0.0
var lifetime := FLIGHT_LIFETIME
var distance_left := 0.0
var launch_origin := Vector2.ZERO
var ignored_platforms: Array[RID] = []

static func travel_range(charge: float) -> float:
    return lerpf(300.0, 600.0, charge)

func launch(owner_qa: Node, origin: Vector2, initial_velocity: Vector2, charge: float) -> void:
    qa = owner_qa
    global_position = origin
    launch_origin = origin
    velocity = initial_velocity
    power = charge
    distance_left = travel_range(charge)
    ignored_platforms = preload("res://scripts/area_projectile_terrain.gd").one_way_exclusions(qa)
    var visual: AnimatedSprite2D = qa._make_effect("throw_flight")
    add_child(visual)
    visual.flip_h = velocity.x < 0.0
    visual.play("throw_flight")

func _physics_process(delta: float) -> void:
    lifetime -= delta
    if lifetime <= 0.0:
        queue_free()
        return
    velocity.y += FLIGHT_GRAVITY * delta
    var motion := (velocity * delta).limit_length(distance_left)
    var end := global_position + motion
    var query := PhysicsRayQueryParameters2D.create(global_position, end, 1 | 4, ignored_platforms)
    query.collide_with_areas = true
    query.hit_from_inside = true
    var hit := get_world_2d().direct_space_state.intersect_ray(query)
    if hit.is_empty():
        global_position = end
        distance_left -= motion.length()
        if distance_left <= 0.001:
            queue_free()
        return
    impacted.emit(hit.position)
    var target := hit.collider as Node2D
    var damage_target := target
    if is_instance_valid(target) and not target.is_in_group("rogue_test_enemies") and target.get_parent().is_in_group("rogue_test_enemies"):
        damage_target = target.get_parent() as Node2D
    if is_instance_valid(damage_target) and (damage_target == qa.get_node_or_null("TestEnemy") or damage_target.is_in_group("rogue_test_enemies")):
        qa.projectile_hit(damage_target, power)
    var embedded: AnimatedSprite2D = qa._make_effect("throw_embed")
    if is_instance_valid(target):
        target.add_child(embedded)
    else:
        qa.add_child(embedded)
    embedded.global_position = hit.position
    # The exposed head in the contact sheet points diagonally upper-left.
    embedded.global_rotation = velocity.angle() - Vector2(-1, -1).angle()
    embedded.animation_finished.connect(embedded.queue_free)
    embedded.play("throw_embed")
    queue_free()
