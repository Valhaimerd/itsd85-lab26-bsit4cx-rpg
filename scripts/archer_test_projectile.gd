extends Node2D

signal impacted(at: Vector2)

const ARROW_GRAVITY := 500.0
const FLIGHT_LIFETIME := 3.0

var qa: Node
var velocity := Vector2.ZERO
var launch_velocity := Vector2.ZERO
var kind := "basic"
var damage_scale := 1.0
var lifetime := FLIGHT_LIFETIME
var hit_ids: Dictionary = {}
var visual: AnimatedSprite2D
var rain_limited := false
var rain_center := Vector2.ZERO
var rain_radius := 0.0
var rain_surface: CollisionObject2D

func configure_rain(center: Vector2, radius: float, surface: CollisionObject2D) -> void:
    rain_limited = true
    rain_center = center
    rain_radius = radius
    rain_surface = surface

func launch(owner_qa: Node, origin: Vector2, initial_velocity: Vector2, projectile_kind: String) -> void:
    qa = owner_qa
    global_position = origin
    velocity = initial_velocity
    launch_velocity = initial_velocity
    kind = projectile_kind
    if kind == "rain" and (not rain_limited or rain_radius <= 0.0 or not is_instance_valid(rain_surface)):
        queue_free()
        return
    var action := "power_flight" if kind == "power" else ("rain_arrow" if kind == "rain" else ("bundle_flight" if kind == "bundle" else "arrow_flight"))
    visual = qa._make_effect(action)
    add_child(visual)
    visual.rotation = velocity.angle() if kind in ["basic", "power", "barrage"] else 0.0
    if kind in ["bundle", "rain"]:
        visual.flip_h = velocity.x < 0.0
    if kind == "bundle":
        var native_angle := -3.0 * PI / 4.0 if visual.flip_h else -PI / 4.0
        visual.rotation = velocity.angle() - native_angle
    if kind == "rain":
        visual.modulate = Color.WHITE * randf_range(0.65, 1.0)
        visual.modulate.a = 1.0
    visual.play(action)

func _physics_process(delta: float) -> void:
    lifetime -= delta
    if lifetime <= 0.0 or not is_instance_valid(qa):
        queue_free()
        return
    if kind in ["basic", "power", "barrage"]:
        velocity.y += ARROW_GRAVITY * delta
        visual.rotation = velocity.angle()
    var destination := global_position + velocity * delta
    if kind == "bundle":
        global_position = destination
        var camera: Camera2D = qa.get_node("Camera2D")
        if global_position.y < camera.get_screen_center_position().y - 420.0:
            queue_free()
        return
    var excluded: Array[RID] = []
    if kind != "rain":
        excluded.assign(qa.arrow_collision_exclusions())
    for id in hit_ids:
        var prior := instance_from_id(id) as CollisionObject2D
        if prior != null:
            excluded.append(prior.get_rid())
    var start := global_position
    for _i in range(12):
        var query := PhysicsRayQueryParameters2D.create(start, destination, 1 | 4, excluded)
        query.collide_with_areas = true
        query.hit_from_inside = true
        var hit := get_world_2d().direct_space_state.intersect_ray(query)
        if hit.is_empty():
            global_position = destination
            return
        var collider: Object = hit.collider
        var enemy := preload("res://scripts/projectile_enemy_target.gd").enemy_from_collider(collider)
        if kind == "rain" and rain_limited:
            var inside_area := rain_center.distance_to(hit.position) <= rain_radius + 0.05
            var floor_contact: bool = hit.normal.y < -0.1 and hit.position.y >= rain_center.y - 0.05
            if not inside_area or (not enemy and not floor_contact):
                excluded.append(collider.get_rid())
                continue
        if kind != "rain":
            impacted.emit(hit.position)
        qa.archer_impact_sound(hit.position)
        if enemy:
            if not hit_ids.has(enemy.get_instance_id()):
                hit_ids[enemy.get_instance_id()] = true
                qa.archer_arrow_hit(enemy, kind, damage_scale, velocity.x)
            if kind == "rain":
                excluded.append(collider.get_rid())
                start = hit.position + velocity.normalized() * 0.1
                continue
        var embed_name := "rain_embed" if kind == "rain" else "arrow_embed"
        var visual_position: Vector2 = hit.position + Vector2(0, -12) if kind == "rain" else hit.position
        var embed: AnimatedSprite2D = qa._play_effect_at(embed_name, visual_position)
        if kind != "rain":
            embed.flip_h = false
            embed.global_rotation = velocity.angle()
            if collider is Area2D:
                embed.reparent(collider, true)
        queue_free()
        return
    global_position = destination
