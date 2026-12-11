extends Node2D

signal impacted(at: Vector2, collider: Object)

var qa: Node
var velocity := Vector2.ZERO
var distance_left := 0.0
const MASK := 1 | 4 | 16
var excluded_colliders: Array[RID] = []

static func collision_exclusions(owner_qa: Node) -> Array[RID]:
    var excluded := preload("res://scripts/area_projectile_terrain.gd").one_way_exclusions(owner_qa)
    excluded.append(owner_qa.body.get_rid())
    return excluded

static func trace(space: PhysicsDirectSpaceState2D, origin: Vector2, destination: Vector2, excluded: Array[RID]) -> Dictionary:
    var query := PhysicsRayQueryParameters2D.create(origin, destination, MASK, excluded)
    query.collide_with_areas = true
    query.hit_from_inside = true
    return space.intersect_ray(query)

func launch(owner_qa: Node, origin: Vector2, direction: Vector2) -> void:
    qa = owner_qa
    distance_left = qa.BOLT_TRAVEL_DISTANCE
    global_position = origin
    velocity = direction.normalized() * qa.BOLT_SPEED
    excluded_colliders = collision_exclusions(qa)
    var sprite: AnimatedSprite2D = qa._make_effect("penance_bolt_flight")
    add_child(sprite)
    sprite.rotation = velocity.angle()
    sprite.play("penance_bolt_flight")

func _physics_process(delta: float) -> void:
    if not is_instance_valid(qa):
        queue_free()
        return
    var motion := (velocity * delta).limit_length(distance_left)
    var destination := global_position + motion
    var hit := trace(get_world_2d().direct_space_state, global_position, destination, excluded_colliders)
    if hit.is_empty():
        global_position = destination
        distance_left -= motion.length()
        if distance_left <= 0.001:
            queue_free()
    else:
        impacted.emit(hit.position, hit.collider)
        qa.penance_impact(hit.position, hit.collider)
        queue_free()
