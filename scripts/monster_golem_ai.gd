extends "res://scripts/monster_treant_ai.gd"
const GOLEM_SCALE := 2.0 * 57.5 / 88.5
const IMPACT_OFFSET := 46.0
const IMPACT_RADIUS := 100.0
const TRIGGER_RADIUS := IMPACT_RADIUS * 0.5
var impact_done := false
func _physics_process(delta: float) -> void:
    super._physics_process(delta)
    # A one-way bridge permits upward travel; restore collision when jumping
    # so the large body can land even when the pit was too shallow to clear it.
    if velocity.y < 0.0 and is_instance_valid(drop_body):
        remove_collision_exception_with(drop_body)
        drop_body = null

func _traverse_one_way(destination: Vector2) -> bool:
    var traversing := super._traverse_one_way(destination)
    if traversing and velocity.y < 0.0 and is_instance_valid(drop_body):
        remove_collision_exception_with(drop_body)
        drop_body = null
    return traversing

func _ready() -> void:
    super._ready()
    health = FOREST_CATALOG.VITALS.golem.x
    move_speed = FOREST_CATALOG.VITALS.golem.y
    jump_speed = move_speed
    approach_distance = 100.0
    var shape := RectangleShape2D.new()
    shape.size = Vector2(116, 116)
    var body_shape := get_node("CollisionShape2D") as CollisionShape2D
    body_shape.shape = shape
    body_shape.position = Vector2(0,-58)
    var hurt := get_node("WolfHurtbox").get_child(0) as CollisionShape2D
    hurt.shape = shape
    hurt.position = body_shape.position
    idle_audio.cue = "6_idle"
    _animation("idle")
func _animation(action: String) -> void:
    var actual := "jump" if action == "move" and not is_on_floor() else action
    if not sprite.sprite_frames.has_animation(actual): actual = action
    if sprite.animation != actual or not sprite.is_playing(): sprite.play(actual)
    sprite.speed_scale = 0.5 if actual == "death" else 1.0
    var factor := 1.02 if actual == "attack" else (0.91 if actual == "death" else 1.0)
    var y := 383.1 if actual == "attack" else (381.6 if actual == "death" else (377.0 if actual == "jump" else 378.0))
    sprite.scale = Vector2.ONE * GOLEM_SCALE * factor
    sprite.position.y = (y - 428.0) * GOLEM_SCALE
func _jump_obstacle(destination: Vector2) -> bool:
    if not is_on_floor() or jump_retry > 0.0 or destination.y >= global_position.y - 40.0: return false
    var direction := signf(destination.x - global_position.x)
    if direction == 0.0 or _solid_above(): return false
    var space := get_world_2d().direct_space_state
    var low := PhysicsRayQueryParameters2D.create(global_position + Vector2(0, -20), global_position + Vector2(direction * 64.0, -20), 1)
    var wall := space.intersect_ray(low)
    if wall.is_empty() or wall.collider.is_in_group("qa_drop_platform"): return false
    var high := PhysicsRayQueryParameters2D.create(global_position + Vector2(0, -135), global_position + Vector2(direction * 64.0, -135), 1)
    if not space.intersect_ray(high).is_empty(): return false
    facing = direction
    sprite.flip_h = facing < 0.0
    jump_direction = direction
    jump_speed = move_speed
    velocity = Vector2(direction * move_speed, -sqrt(2.0 * 1400.0 * 140.0))
    jump_retry = 1.0
    _animation("move")
    return true
func _solid_above() -> bool:
    var ray := PhysicsRayQueryParameters2D.create(global_position + Vector2(0, -117), global_position + Vector2(0, -257), 1)
    var excluded: Array[RID] = [get_rid()]
    for i in range(16):
        ray.exclude = excluded
        var result := get_world_2d().direct_space_state.intersect_ray(ray)
        if result.is_empty(): return false
        if not result.collider.is_in_group("qa_drop_platform"): return true
        excluded.append(result.rid)
    return true
func _inside_bite_trigger(center: Vector2, direction: float) -> bool:
    if not is_instance_valid(target.collision): return false
    var c: CollisionShape2D = target.collision
    var half: Vector2 = c.shape.size * c.global_scale.abs() * 0.5
    var rel := center - (global_position + Vector2(direction * IMPACT_OFFSET, 0))
    var nearest := Vector2(clampf(0.0, rel.x - half.x, rel.x + half.x), clampf(0.0, rel.y - half.y, rel.y + half.y))
    return nearest.length_squared() <= TRIGGER_RADIUS * TRIGGER_RADIUS and _sweep_clear(center)
func _begin_attack() -> void:
    sweep_hits.clear()
    impact_done = false
    _animation("attack")
    audio.play_cue("6_attack", self)
func _advance_attack(delta: float) -> void:
    elapsed += delta
    velocity.x = 0
    _status_move_and_slide()
    if not impact_done and elapsed >= 0.6:
        impact_done = true
        _golem_impact()
        audio.play_cue("6_impact", global_position + Vector2(facing * IMPACT_OFFSET, 0))
        var center := global_position + Vector2(facing * IMPACT_OFFSET, 0)
        for actor in get_tree().get_nodes_in_group("wolf_target_actors"):
            if actor.mode != "alive" or not is_instance_valid(actor.collision): continue
            var half: Vector2 = actor.collision.shape.size * actor.collision.global_scale.abs() * 0.5
            var rel: Vector2 = actor.collision.global_position - center
            var nearest := Vector2(clampf(0.0, rel.x - half.x, rel.x + half.x), clampf(0.0, rel.y - half.y, rel.y + half.y))
            if nearest.length_squared() > IMPACT_RADIUS * IMPACT_RADIUS or not _sweep_clear(actor.collision.global_position): continue
            if not preload("res://scripts/stage_damage.gd").try_hit(actor, 22.0, true): continue
            var status = actor.get_node_or_null("MonsterQAStun")
            if status and actor.mode == "alive": status.apply_stun(signf(actor.body.global_position.x - center.x) if absf(actor.body.global_position.x - center.x) > 0.01 else facing)
    if elapsed >= 1.4:
        state = "idle"
        cooldown = 3.0
        idle_audio.attack_finished()
func _golem_impact() -> void:
    var frames := SpriteFrames.new()
    frames.set_animation_speed("default",10)
    frames.set_animation_loop("default",false)
    var texture := load("res://assets/monsters/forest_qa/effects/golem_seismic_impact.png") as Texture2D
    for i in range(8):
        var atlas := AtlasTexture.new()
        atlas.atlas = texture
        atlas.region = Rect2(i*64,0,64,64)
        frames.add_frame("default",atlas)
    var fx := AnimatedSprite2D.new()
    fx.sprite_frames = frames
    fx.set_meta("monster_effect_owner",get_instance_id())
    get_parent().add_child(fx)
    fx.scale = Vector2.ONE * (IMPACT_RADIUS * 2.0 / 64.0)
    # Visible dust sits above the cell's lower edge; compensate at ground contact.
    fx.global_position = global_position + Vector2(facing * IMPACT_OFFSET, -32.0 * fx.scale.y + 8.0)
    fx.flip_h = facing < 0
    fx.animation_finished.connect(fx.queue_free)
    fx.play()
func _die() -> void:
    _disable_damage_hitbox()
    if state == "dead": return
    if state == "warning": _end_warning()
    state = "dead"
    velocity.x = 0
    if is_instance_valid(drop_body): remove_collision_exception_with(drop_body); drop_body = null
    idle_audio.set_process(false)
    if is_instance_valid(idle_audio.idle_player): idle_audio.idle_player.stop()
    _animation("death")
    audio.play_cue("6_death",self)
