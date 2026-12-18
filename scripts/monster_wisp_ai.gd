extends "res://scripts/monster_spider_ai.gd"

const WISP_BASE_SCALE := 2.0 * 23.0 / 55.5
const WISP_SCALE := WISP_BASE_SCALE * 1.3
const FLOAT_RISE := 92.0
const FLOAT_SPEED := FLOAT_RISE / 0.75
const SPARK_SPEED := 691.2
var floating := false
var float_base_y := 0.0

func _ready() -> void:
    super._ready()
    health = FOREST_CATALOG.VITALS.wisp.x
    move_speed = FOREST_CATALOG.VITALS.wisp.y
    jump_speed = move_speed
    var collision := get_node("CollisionShape2D") as CollisionShape2D
    var shape := RectangleShape2D.new()
    shape.size = Vector2(39, 52)
    collision.shape = shape
    collision.position = Vector2(0, -26)
    var hurt := get_node("WolfHurtbox").get_child(0) as CollisionShape2D
    var hurt_shape := RectangleShape2D.new()
    hurt_shape.size = Vector2(40, 40)
    hurt.shape = hurt_shape
    get_node("WolfHurtbox/SpiderHead").free()
    idle_audio.cue = "4_idle"
    _animation("idle")

func _animation(action: String) -> void:
    var actual := "jump" if action == "move" and not is_on_floor() and not floating else action
    if not sprite.sprite_frames.has_animation(actual): actual = action
    if sprite.animation != actual or not sprite.is_playing(): sprite.play(actual)
    sprite.speed_scale = 1.0
    var factor := 0.67 if actual == "move" else (0.75 if actual == "attack" else (0.68 if actual == "death" else (0.91 if actual == "jump" else 1.0)))
    var y := 365.0
    sprite.scale = Vector2.ONE * WISP_SCALE * factor
    sprite.position.y = (y - 428.0) * WISP_BASE_SCALE + 12.0
    var hurt_area := get_node_or_null("WolfHurtbox")
    if hurt_area and hurt_area.get_child_count() > 0:
        var hurt := hurt_area.get_child(0) as CollisionShape2D
        hurt.position = sprite.position + Vector2(0, 4.0 * WISP_SCALE)

func _can_act_airborne() -> bool:
    return floating

func _physics_process(delta: float) -> void:
    if state != "dead" and statuses and (not statuses.can_attack() or statuses.has_status("root")):
        super._physics_process(delta)
        return
    if state != "dead":
        var nearby := false
        for actor in get_tree().get_nodes_in_group("wolf_target_actors"):
            if can_detect_actor(actor) and is_instance_valid(actor.body) and actor.body.global_position.distance_to(global_position) <= 2.0 * CELL:
                nearby = true
                break
        if nearby and not floating and is_on_floor() and (not is_instance_valid(navigator) or not navigator.committed()):
            floating = true
            float_base_y = global_position.y
        if floating:
            var desired := float_base_y - FLOAT_RISE if nearby else float_base_y
            var difference := desired - global_position.y
            var step := clampf(difference / delta, -FLOAT_SPEED, FLOAT_SPEED)
            velocity.y = step - 1400.0 * delta
            if not nearby and is_on_floor():
                floating = false
                velocity.y = 0.0
    super._physics_process(delta)

func _hold_attack_range(diff: Vector2) -> bool:
    if not is_on_floor() and not floating: return false
    if cooldown <= 0.0 and _inside_bite_trigger(target.collision.global_position, facing): return false
    if absf(diff.x) < 256.0:
        var back := -signf(diff.x) if absf(diff.x) > 1.0 else -facing
        var support := true
        if not floating:
            var ray := PhysicsRayQueryParameters2D.create(global_position + Vector2(back * 32, -10), global_position + Vector2(back * 32, 12), 1)
            support = not get_world_2d().direct_space_state.intersect_ray(ray).is_empty()
        if support and not test_move(global_transform, Vector2(back * 8.0, 0)):
            velocity.x = back * move_speed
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
    audio.play_cue("4_attack", self)

func _advance_attack(delta: float) -> void:
    elapsed += delta
    velocity.x = 0.0
    _status_move_and_slide()
    if not released and elapsed >= 0.4:
        released = true
        if can_detect_actor(target):
            var origin := sprite.global_position
            var direction: Vector2 = target.collision.global_position - origin
            if direction.length_squared() > 0.0:
                var spark = preload("res://scripts/monster_spider_web.gd").new()
                spark.speed = SPARK_SPEED
                spark.remaining = 6.0
                spark.damage = 8.0
                spark.flight_asset = "wisp_spark_flight"
                spark.impact_asset = "wisp_spark_impact"
                spark.visual_scale = WISP_BASE_SCALE * 1.5 * 1.3
                spark.impact_scale_multiplier = 1.7 / 1.3
                spark.impact_cue = "4_impact"
                spark.applies_web_slow = false
                get_parent().add_child(spark)
                spark.launch(origin, direction, self)
    if elapsed >= 1.0:
        state = "idle"
        cooldown = 5.0
        idle_audio.attack_finished()

func _die() -> void:
    _disable_damage_hitbox()
    if state == "dead": return
    if state == "warning": _end_warning()
    floating = false
    state = "dead"
    velocity.x = 0.0
    jump_direction = 0.0
    if is_instance_valid(drop_body): remove_collision_exception_with(drop_body); drop_body = null
    idle_audio.set_process(false)
    if is_instance_valid(idle_audio.idle_player): idle_audio.idle_player.stop()
    _animation("death")
    audio.play_cue("4_death", self)
