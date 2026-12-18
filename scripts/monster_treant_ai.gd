extends "res://scripts/monster_wolf_ai.gd"

const TREANT_SCALE := 2.0 * 46.0 / 88.5
const SWEEP_START_X := 4.0
const SWEEP_WIDTH := 48.0
const SWEEP_TOP := -53.0
const SWEEP_HEIGHT := 38.0
const SWEEP_START := 5.0 / 15.0
const SWEEP_END := 7.0 / 15.0
var sweep_hits: Dictionary = {}
var sweep_emitted := false

func _ready() -> void:
    super._ready()
    health = FOREST_CATALOG.VITALS.treant.x
    move_speed = FOREST_CATALOG.VITALS.treant.y
    approach_distance = 16.0
    jump_speed = move_speed
    var collider := get_node("CollisionShape2D") as CollisionShape2D
    var shape := RectangleShape2D.new()
    shape.size = Vector2(40, 68)
    collider.shape = shape
    collider.position = Vector2(0, -34)
    var hurt := get_node("WolfHurtbox").get_child(0) as CollisionShape2D
    hurt.shape = shape
    hurt.position = collider.position
    idle_audio.cue = "2_idle"
    _animation("idle")

func _animation(action: String) -> void:
    var actual := "jump" if action == "move" and not is_on_floor() else action
    if not sprite.sprite_frames.has_animation(actual): actual = action
    if sprite.animation != actual or not sprite.is_playing(): sprite.play(actual)
    sprite.speed_scale = 1.5 if actual == "attack" else 1.0
    var factor := 0.87 if actual == "attack" else (0.86 if actual == "death" else 1.0)
    var y := 394.0 if actual == "attack" else (387.0 if actual in ["move", "jump"] else 388.0)
    sprite.scale = Vector2.ONE * TREANT_SCALE * factor
    sprite.position.y = (y - 428.0) * TREANT_SCALE

func _inside_bite_trigger(player_center: Vector2, direction: float) -> bool:
    if not is_instance_valid(target) or not is_instance_valid(target.collision): return false
    var collider: CollisionShape2D = target.collision
    if collider.disabled or not collider.shape is RectangleShape2D: return false
    var size: Vector2 = collider.shape.size * collider.global_scale.abs()
    var target_rect := Rect2(player_center - size * 0.5, size)
    var width := SWEEP_WIDTH * 7.0 / 8.0
    var x := SWEEP_START_X if direction > 0 else -SWEEP_START_X - width
    var trigger := Rect2(global_position + Vector2(x, SWEEP_TOP), Vector2(width, SWEEP_HEIGHT))
    return trigger.intersects(target_rect, true) and _sweep_clear(player_center)

func _hold_attack_range(_diff: Vector2) -> bool:
    if not is_on_floor() or not _inside_bite_trigger(target.collision.global_position, facing): return false
    if cooldown <= 0.0: return false
    velocity.x = 0.0
    _animation("idle")
    return true

func _sweep_clear(point: Vector2) -> bool:
    var ray := PhysicsRayQueryParameters2D.create(global_position + Vector2(0, -36), point, 1 | 32)
    var excluded: Array[RID] = []
    for i in range(16):
        ray.exclude = excluded
        var result := get_world_2d().direct_space_state.intersect_ray(ray)
        if result.is_empty(): return true
        if not result.collider.is_in_group("qa_drop_platform"): return false
        excluded.append(result.rid)
    return false

func _begin_attack() -> void:
    sweep_hits.clear()
    sweep_emitted = false
    _animation("attack")
    audio.play_cue("2_attack", self)

func _advance_attack(delta: float) -> void:
    var previous := elapsed
    elapsed += delta
    velocity.x = 0.0
    _status_move_and_slide()
    if not sweep_emitted and elapsed >= SWEEP_START:
        sweep_emitted = true
        _sweep_effect()
    if elapsed >= SWEEP_START and previous < SWEEP_END:
        var area := Rect2(global_position + Vector2(SWEEP_START_X if facing > 0 else -SWEEP_START_X - SWEEP_WIDTH, SWEEP_TOP), Vector2(SWEEP_WIDTH, SWEEP_HEIGHT))
        for actor in get_tree().get_nodes_in_group("wolf_target_actors"):
            if actor.mode != "alive" or sweep_hits.has(actor.get_instance_id()) or not is_instance_valid(actor.collision): continue
            var collider: CollisionShape2D = actor.collision
            if collider.disabled or not collider.shape is RectangleShape2D: continue
            var size: Vector2 = collider.shape.size * collider.global_scale.abs()
            if not area.intersects(Rect2(collider.global_position - size * 0.5, size)): continue
            if not _sweep_clear(collider.global_position): continue
            sweep_hits[actor.get_instance_id()] = true
            if not preload("res://scripts/stage_damage.gd").try_hit(actor, 10.0, true): continue
            actor.body.velocity.x = facing * 180.0
            audio.play_cue("2_impact", actor.body)
    if elapsed >= 0.8:
        state = "idle"
        cooldown = 3.0
        idle_audio.attack_finished()

func _sweep_effect() -> void:
    var texture := load("res://assets/monsters/forest_qa/effects/treant_sweep.png") as Texture2D
    var frames := SpriteFrames.new()
    frames.set_animation_speed("default", 10.0)
    frames.set_animation_loop("default", false)
    for i in range(8):
        var atlas := AtlasTexture.new()
        atlas.atlas = texture
        atlas.region = Rect2(i * 64, 0, 64, 64)
        frames.add_frame("default", atlas)
    var effect := AnimatedSprite2D.new()
    effect.name = "TreantSweep"
    effect.sprite_frames = frames
    effect.flip_h = facing < 0.0
    effect.z_index = 2
    effect.set_meta("monster_effect_owner", get_instance_id())
    get_parent().add_child(effect)
    effect.global_position = sprite.global_position + Vector2(30.0 * facing, 0)
    effect.scale = Vector2.ONE * TREANT_SCALE
    effect.animation_finished.connect(effect.queue_free)
    effect.play()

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
    audio.play_cue("2_death", self)

func _solid_above() -> bool:
    var ray := PhysicsRayQueryParameters2D.create(global_position + Vector2(0, -69), global_position + Vector2(0, -211), 1)
    var excluded: Array[RID] = []
    for i in range(16):
        ray.exclude = excluded
        var result := get_world_2d().direct_space_state.intersect_ray(ray)
        if result.is_empty(): return false
        if not result.collider.is_in_group("qa_drop_platform"): return true
        excluded.append(result.rid)
    return true

func _fire_jump_clear(direction: float, speed: float) -> bool:
    var query := PhysicsShapeQueryParameters2D.new()
    query.shape = (get_node("CollisionShape2D") as CollisionShape2D).shape
    query.collision_mask = 1
    var excluded: Array[RID] = [get_rid()]
    for platform in get_tree().get_nodes_in_group("qa_drop_platform"):
        if platform is CollisionObject2D: excluded.append(platform.get_rid())
    query.exclude = excluded
    var launch := sqrt(2.0 * 1400.0 * 140.0)
    for i in range(1, 18):
        var t := float(i) * 0.05
        var foot := global_position + Vector2(direction * speed * t, -launch * t + 700.0 * t * t)
        query.transform = Transform2D(0.0, foot + Vector2(0, -34))
        if not get_world_2d().direct_space_state.intersect_shape(query, 1).is_empty(): return false
    return true
