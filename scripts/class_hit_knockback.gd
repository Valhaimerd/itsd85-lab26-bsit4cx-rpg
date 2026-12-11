extends Node
var remaining := 0.0
var distance := 0.0
var direction := 1.0
var duration := 0.4

static func can_displace(target: Node) -> bool:
    return is_instance_valid(target) and not (target.has_method("is_knockback_immune") and target.is_knockback_immune())

static func push(target: Node, sign_x: float, native_distance: float, seconds: float = 0.4) -> void:
    if not can_displace(target) or not target is CharacterBody2D or not target.is_inside_tree(): return
    var motion = target.get_node_or_null("ClassHitKnockback")
    if not motion:
        motion = load("res://scripts/class_hit_knockback.gd").new()
        motion.name = "ClassHitKnockback"
        target.add_child(motion)
    motion.direction = signf(sign_x) if sign_x != 0 else 1.0
    motion.distance = native_distance * 2.0
    motion.duration = maxf(seconds, 0.001)
    motion.remaining = motion.duration

# Accumulate unfinished skill pushes so rapid consecutive hits each count.
static func skill_push(target: Node2D, sign_x: float, native_distance: float) -> void:
    if not can_displace(target) or not target.is_inside_tree(): return
    var side := signf(sign_x) if sign_x != 0.0 else 1.0
    if target is CharacterBody2D:
        var motion = target.get_node_or_null("ClassHitKnockback")
        var pending := 0.0
        if motion and motion.remaining > 0.0:
            pending = motion.direction * motion.distance * pow(motion.remaining / motion.duration, 2.0)
        var total: float = pending + side * native_distance * 2.0
        if is_zero_approx(total):
            if motion: motion.remaining = 0.0
            return
        push(target, signf(total), absf(total) / 2.0, 0.2)
    elif target is Area2D:
        var query := PhysicsRayQueryParameters2D.create(target.global_position + Vector2(0, -40), target.global_position + Vector2(side * native_distance * 2.0, -40), 1)
        if target.get_world_2d().direct_space_state.intersect_ray(query).is_empty():
            target.global_position.x += side * native_distance * 2.0

static func skill_push_from(target: Node2D, origin: Vector2, fallback: float, native_distance: float) -> void:
    var offset := target.global_position.x - origin.x
    skill_push(target, signf(offset) if absf(offset) > 0.1 else fallback, native_distance)

static func overlaps(attacker: Node2D, target: Node2D, facing: float, left: float, right: float, top: float, bottom: float) -> bool:
    var rect := Rect2(attacker.global_position + Vector2(left if facing >= 0 else -right, top), Vector2(right - left, bottom - top))
    var target_rect := Rect2(target.global_position + Vector2(-20, -80), Vector2(40, 80))
    if target.has_method("get_damage_bounds"):
        target_rect = target.get_damage_bounds()
    else:
        var collision := target.get_node_or_null("CollisionShape2D") as CollisionShape2D
        if collision and collision.shape is RectangleShape2D:
            var size: Vector2 = collision.shape.size * collision.global_scale.abs()
            target_rect = Rect2(collision.global_position - size * 0.5, size)
    return preload("res://scripts/combat_hurtbox.gd").overlaps(target, rect, target_rect, true)

func _physics_process(delta: float) -> void:
    if remaining <= 0: return
    var before: float = remaining / duration
    remaining = maxf(0.0, remaining - delta)
    var after: float = remaining / duration
    var body := get_parent() as CharacterBody2D
    if not can_displace(body) or body.move_and_collide(Vector2(direction * distance * (before * before - after * after), 0)):
        remaining = 0.0
