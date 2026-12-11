extends Node2D

signal impacted(at: Vector2)

const FLIGHT_GRAVITY := 500.0
const FLIGHT_LIFETIME := 2.5

var qa: Node
var velocity := Vector2.ZERO
var launch_velocity := Vector2.ZERO
var kind := "dagger"
var lifetime := FLIGHT_LIFETIME
var distance_left := INF

func launch(owner_qa: Node, origin: Vector2, initial_velocity: Vector2, projectile_kind: String) -> void:
    qa = owner_qa
    global_position = origin
    velocity = initial_velocity
    launch_velocity = initial_velocity
    kind = projectile_kind
    if kind == "dagger":
        distance_left = qa.DAGGER_TRAVEL_DISTANCE
    var action := "dagger_flight" if kind == "dagger" else "sack_flight"
    var visual: AnimatedSprite2D = qa._make_effect(action)
    add_child(visual)
    visual.rotation = velocity.angle()
    visual.play(action)

func _physics_process(delta: float) -> void:
    lifetime -= delta
    if (kind != "dagger" and lifetime <= 0.0) or not is_instance_valid(qa):
        queue_free()
        return
    if kind == "sack":
        velocity.y += FLIGHT_GRAVITY * delta
    var motion := (velocity * delta).limit_length(distance_left)
    var end := global_position + motion
    var excluded: Array[RID] = []
    var query := PhysicsRayQueryParameters2D.create(global_position, end, 1 | 4, excluded)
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
    if kind == "dagger":
        var enemy := preload("res://scripts/projectile_enemy_target.gd").enemy_from_collider(hit.collider)
        if enemy: qa.dagger_hit(enemy, hit.position, velocity.x)
        var embedded: AnimatedSprite2D = qa._play_effect_at("dagger_embed", hit.position)
        if hit.collider is Node2D:
            embedded.reparent(hit.collider, true)
        embedded.flip_h = false
        embedded.global_rotation = velocity.angle()
    else:
        qa.powder_impact(hit.position, hit.normal)
    queue_free()

