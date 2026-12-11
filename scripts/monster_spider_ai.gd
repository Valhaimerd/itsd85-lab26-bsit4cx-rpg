extends "res://scripts/monster_wolf_ai.gd"
const SPIDER_SCALE := 2.0 * 46.0 / 57.5
var released := false
func _ready() -> void:
    super._ready()
    health = FOREST_CATALOG.VITALS.giant_spider.x
    move_speed = FOREST_CATALOG.VITALS.giant_spider.y
    jump_speed = move_speed
    var collision := get_node("CollisionShape2D") as CollisionShape2D
    var shape := RectangleShape2D.new()
    shape.size = Vector2(100, 64)
    collision.shape = shape
    collision.position = Vector2(0, -32)
    var hurt := get_node("WolfHurtbox").get_child(0) as CollisionShape2D
    var abdomen := RectangleShape2D.new()
    abdomen.size = Vector2(72, 64)
    hurt.shape = abdomen
    hurt.position = Vector2(0, -54)
    var head := CollisionShape2D.new()
    head.name = "SpiderHead"
    var head_shape := RectangleShape2D.new()
    head_shape.size = Vector2(36, 44)
    head.shape = head_shape
    head.position = Vector2(52 * facing, -44)
    get_node("WolfHurtbox").add_child(head)
    idle_audio.cue = "3_idle"
    approach_distance = 512.0
    maintain_visible_level = true
    _animation("idle")
func _animation(action: String) -> void:
    var actual := "jump" if action == "move" and not is_on_floor() else action
    if not sprite.sprite_frames.has_animation(actual): actual = action
    if sprite.animation != actual or not sprite.is_playing(): sprite.play(actual)
    sprite.speed_scale = 1.0
    var factor := 0.82 if actual == "attack" else (0.88 if actual == "death" else 1.0)
    var y := 396.4 if actual == "attack" else (396.3 if actual == "death" else (394.0 if actual in ["move", "jump"] else 395.0))
    sprite.scale = Vector2.ONE * SPIDER_SCALE * factor
    sprite.position.y = (y - 428.0) * SPIDER_SCALE
func _inside_bite_trigger(center: Vector2, direction: float) -> bool:
    if not is_instance_valid(target) or not is_instance_valid(target.collision): return false
    return _in_ranged_trigger(target.collision, center, direction)

func _can_shoot_at(actor: Node) -> bool:
    var center: Vector2 = actor.collision.global_position
    var direction := signf(center.x - global_position.x)
    return _in_ranged_trigger(actor.collision, center, facing if direction == 0.0 else direction)

func _in_ranged_trigger(collider: CollisionShape2D, center: Vector2, direction: float) -> bool:
    if collider.disabled or not collider.shape is RectangleShape2D: return false
    var half: Vector2 = collider.shape.size * collider.global_scale.abs() * 0.5
    var relative := center - global_position
    var nearest := Vector2(clampf(0.0, relative.x - half.x, relative.x + half.x), clampf(0.0, relative.y - half.y, relative.y + half.y))
    if nearest.length_squared() <= pow(2.0 * CELL, 2): return true
    var forward := relative.x * direction
    var left := maxf(0.0, forward - half.x)
    var right := minf(5.0 * CELL, forward + half.x)
    if left > right: return false
    var nearest_forward := Vector2(left, nearest.y)
    return nearest_forward.length_squared() <= pow(6.0 * CELL, 2)
func _hold_attack_range(diff: Vector2) -> bool:
    if not is_on_floor() or absf(diff.y) > 100.0: return false
    if cooldown <= 0.0 and _inside_bite_trigger(target.collision.global_position, facing): return false
    if absf(diff.x) < 256.0:
        var back := -signf(diff.x) if absf(diff.x)>1.0 else -facing
        var space := get_world_2d().direct_space_state
        var floor_ray := PhysicsRayQueryParameters2D.create(global_position + Vector2(back*48,-10), global_position + Vector2(back*48,12), 1)
        var blocked := test_move(global_transform, Vector2(back * 8.0, 0))
        if not blocked and not space.intersect_ray(floor_ray).is_empty():
            velocity.x = back * move_speed
            _animation("move")
            return true
        if blocked:
            for i in range(get_slide_collision_count()):
                var floor_body = get_slide_collision(i).get_collider()
                if not floor_body is PhysicsBody2D or not floor_body.is_in_group("qa_drop_platform"): continue
                var landing := PhysicsRayQueryParameters2D.create(global_position + Vector2(0, 5), global_position + Vector2(0, 210), 1, [floor_body.get_rid(), get_rid()])
                if not space.intersect_ray(landing).is_empty():
                    drop_body = floor_body
                    add_collision_exception_with(drop_body)
                    velocity = Vector2(0, 35)
                    _animation("move")
                    return true
            if jump_retry <= 0.0 and not _solid_above() and not test_move(global_transform, Vector2(0, -140)) and not test_move(global_transform.translated(Vector2(0, -140)), Vector2(back * 60, 0)):
                jump_direction = back
                jump_speed = move_speed
                velocity = Vector2(back * move_speed, -sqrt(2.0 * 1400.0 * 140.0))
                jump_retry = 1.0
                _animation("move")
                return true
    if cooldown > 0.0 and _inside_bite_trigger(target.collision.global_position, facing):
        velocity.x = 0.0
        _animation("idle")
        return true
    return false
func _begin_attack() -> void:
    released = false
    _animation("attack")
    audio.play_cue("3_attack", self)
func _advance_attack(delta: float) -> void:
    elapsed += delta
    velocity.x = 0.0
    _status_move_and_slide()
    if not released and elapsed >= 0.4:
        released = true
        if can_detect_actor(target):
            var origin := global_position + Vector2(facing*36.0,-32.0)
            var direction: Vector2 = target.collision.global_position - origin
            if direction.length_squared() > 0.0:
                var web = preload("res://scripts/monster_spider_web.gd").new()
                get_parent().add_child(web)
                web.launch(origin, direction, self)
    if elapsed >= 1.0:
        state = "idle"
        cooldown = 6.0
        idle_audio.attack_finished()
func _die() -> void:
    _disable_damage_hitbox()
    if state == "dead": return
    if state == "warning": _end_warning()
    state = "dead"
    velocity.x = 0.0
    jump_direction = 0.0
    if is_instance_valid(drop_body): remove_collision_exception_with(drop_body); drop_body = null
    idle_audio.set_process(false)
    if is_instance_valid(idle_audio.idle_player): idle_audio.idle_player.stop()
    _animation("death")
    audio.play_cue("3_death", self)

func _physics_process(delta: float) -> void:
    super._physics_process(delta)
    _update_damage_area()

func _update_damage_area() -> void:
    var head := get_node_or_null("WolfHurtbox/SpiderHead") as CollisionShape2D
    if head: head.position.x = 52.0 * facing

func get_damage_bounds() -> Rect2:
    var area := get_node("WolfHurtbox")
    var result := Rect2()
    for child in area.get_children():
        var c := child as CollisionShape2D
        if not c or c.disabled or not c.shape is RectangleShape2D: continue
        var size: Vector2 = c.shape.size * c.global_scale.abs()
        var rect := Rect2(c.global_position - size * 0.5, size)
        result = rect if result.size == Vector2.ZERO else result.merge(rect)
    return result

func _jump_obstacle(destination: Vector2) -> bool:
    if not is_on_floor() or jump_retry > 0.0 or destination.y >= global_position.y - 40.0: return false
    var direction := signf(destination.x - global_position.x)
    if direction == 0.0 or _solid_above(): return false
    var space := get_world_2d().direct_space_state
    var low := PhysicsRayQueryParameters2D.create(global_position + Vector2(0, -20), global_position + Vector2(direction * 54.0, -20), 1)
    var wall := space.intersect_ray(low)
    if wall.is_empty() or wall.collider.is_in_group("qa_drop_platform"): return false
    var high := PhysicsRayQueryParameters2D.create(global_position + Vector2(0, -135), global_position + Vector2(direction * 54.0, -135), 1)
    if not space.intersect_ray(high).is_empty(): return false
    facing = direction
    sprite.flip_h = facing < 0.0
    jump_direction = direction
    jump_speed = move_speed
    velocity = Vector2(direction * move_speed, -sqrt(2.0 * 1400.0 * 140.0))
    jump_retry = 1.0
    _animation("move")
    return true
