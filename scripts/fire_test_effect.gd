extends Node2D

const METEOR_SPEED := 950.0 * 1.8
const FIREBALL_SPEED := 650.0
const FIREBALL_LIFETIME := 3.0
const FIREBALL_COLLISION := preload("res://scripts/fireball_collision.gd")
# Two scene units per native pixel; the approved wall is about 24 x 60 pixels.
const WALL_WIDTH := 48.0
const WALL_HEIGHT := 120.0
const WALL_DAMAGE_HALF_WIDTH := 40.0

var qa: Node
var kind := ""
var velocity := Vector2.ZERO
var target := Vector2.ZERO
var impact_normal := Vector2.UP
var remaining := 0.0
var tick := 0.0
var particle_tick := 0.0
var visual: AnimatedSprite2D
var ignored_platforms: Array[RID] = []

func launch(source_actor: Node, effect_kind: String, origin: Vector2, destination: Vector2 = Vector2.ZERO) -> void:
    qa = source_actor
    kind = effect_kind
    global_position = origin
    target = destination
    if kind in ["hostile_test", "friendly_test"]:
        velocity = destination.normalized() * 350.0
        remaining = 4.0
        queue_redraw()
        return
    var action := "fireball_flight" if kind == "fireball" else ("meteor_flight" if kind == "meteor" else "wall_wall_formation")
    visual = qa._make_effect(action)
    add_child(visual)
    visual.play(action)
    if kind == "fireball":
        ignored_platforms = preload("res://scripts/area_projectile_terrain.gd").one_way_exclusions(qa)
        velocity = destination.normalized() * FIREBALL_SPEED
        visual.rotation = velocity.angle()
        remaining = FIREBALL_LIFETIME
    elif kind == "meteor":
        velocity = (destination - origin).normalized() * METEOR_SPEED
        visual.flip_h = velocity.x < 0
        # The bottom of the rock, not the empty corner of its bounding box,
        # contacts the selected surface: approximately (98, 109) in the 128px cell.
        var native_angle := 3.0 * PI / 4.0 if visual.flip_h else PI / 4.0
        visual.rotation = velocity.angle() - native_angle
        visual.position = Vector2(68.0 if visual.flip_h else -68.0, -90.0).rotated(visual.rotation)
        remaining = maxf(3.0, origin.distance_to(destination) / METEOR_SPEED + 0.5)
    else:
        remaining = 8.0
        visual.position.y = -52.0
        visual.animation_finished.connect(_wall_ready)
        var barrier := Area2D.new()
        barrier.collision_layer = 8
        barrier.collision_mask = 0
        barrier.add_to_group("fire_test_barriers")
        add_child(barrier)
        var collider := CollisionShape2D.new()
        var shape := RectangleShape2D.new()
        shape.size = Vector2(WALL_WIDTH, WALL_HEIGHT)
        collider.shape = shape
        collider.position = Vector2(0, -WALL_HEIGHT * 0.5)
        barrier.add_child(collider)
        # Enemy movement uses layer 6; player movement and projectile areas do not.
        var solid := StaticBody2D.new()
        solid.collision_layer = 32
        solid.add_to_group("monster_navigation_obstacle")
        solid.collision_mask = 0
        add_child(solid)
        var solid_collider := CollisionShape2D.new()
        solid_collider.shape = shape
        solid_collider.position = collider.position
        solid.add_child(solid_collider)
        qa.walls.append(self)

func _wall_ready() -> void:
    if is_instance_valid(visual) and visual.animation == "wall_wall_formation":
        visual.animation_finished.disconnect(_wall_ready)
        qa._swap_effect(visual, "wall_wall_hold")

func _physics_process(delta: float) -> void:
    if not is_instance_valid(qa):
        queue_free()
        return
    remaining -= delta
    if kind == "wall":
        particle_tick -= delta
        if particle_tick <= 0.0 and remaining > 0.0:
            particle_tick += 0.16
            var spark: AnimatedSprite2D = qa._play_effect_at("burn_particle", global_position + Vector2(randf_range(-WALL_WIDTH * 0.6, WALL_WIDTH * 0.6), randf_range(-WALL_HEIGHT, -5.0)))
            var tween := spark.create_tween().set_parallel(true)
            tween.tween_property(spark, "position:y", spark.position.y - randf_range(12.0, 24.0), 0.8)
            tween.tween_property(spark, "modulate:a", 0.0, 0.25).set_delay(0.55)
        tick -= delta
        var damage_due := tick <= 0.0
        if damage_due:
            tick += 0.25
        for enemy in get_tree().get_nodes_in_group("rogue_test_enemies"):
            var difference: Vector2 = enemy.global_position - global_position
            var bounds: Rect2 = qa._enemy_bounds(enemy)
            var zone := Rect2(global_position + Vector2(-WALL_DAMAGE_HALF_WIDTH, -WALL_HEIGHT), Vector2(WALL_DAMAGE_HALF_WIDTH * 2.0, WALL_HEIGHT))
            var barrier_rect := Rect2(global_position + Vector2(-WALL_WIDTH * 0.5, -WALL_HEIGHT), Vector2(WALL_WIDTH, WALL_HEIGHT))
            var hurtbox := preload("res://scripts/combat_hurtbox.gd")
            if enemy.alive and hurtbox.overlaps(enemy, zone, bounds):
                if damage_due:
                    qa._fire_skill_hit(enemy, 4.0)
                if not enemy.is_in_group("firewall_physics_blocked") and hurtbox.overlaps(enemy, barrier_rect, bounds) and preload("res://scripts/class_hit_knockback.gd").can_displace(enemy):
                    var side := signf(difference.x)
                    enemy.global_position.x = global_position.x + (1.0 if side == 0.0 else side) * (WALL_WIDTH * 0.5 + bounds.size.x * 0.5 + 1.0)
        if remaining <= 0.0:
            qa._play_effect_at("wall_wall_disappear", global_position + Vector2(0, -52))
            qa.walls.erase(self)
            queue_free()
        return
    if remaining <= 0.0:
        queue_free()
        return
    var next := global_position + velocity * delta
    if kind in ["hostile_test", "friendly_test"]:
        if kind == "hostile_test":
            var barrier_query := PhysicsRayQueryParameters2D.create(global_position, next, 8)
            barrier_query.collide_with_areas = true
            var barrier_hit := get_world_2d().direct_space_state.intersect_ray(barrier_query)
            if not barrier_hit.is_empty() and barrier_hit.collider.is_in_group("fire_test_barriers"):
                qa.blocked_test_projectiles += 1
                queue_free()
                return
        global_position = next
        return
    if kind == "meteor":
        if global_position.distance_to(target) <= velocity.length() * delta:
            global_position = target
            qa._meteor_impact(target, signf(velocity.x), impact_normal)
            queue_free()
        else:
            global_position = next
        return
    var hit := FIREBALL_COLLISION.trace(get_world_2d().direct_space_state, global_position, next, ignored_platforms)
    if not hit.is_empty():
        qa._fireball_impact(hit.position, hit.normal)
        queue_free()
    else:
        global_position = next

func _draw() -> void:
    if kind in ["hostile_test", "friendly_test"]:
        draw_circle(Vector2.ZERO, 6.0, Color("f26d6d") if kind == "hostile_test" else Color("79c9ff"))
