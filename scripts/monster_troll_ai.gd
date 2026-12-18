extends "res://scripts/monster_treant_ai.gd"
const TROLL_SCALE := 2.0 * 69.0 / 102.0
const REACH := 128.0
const TRIGGER := REACH * 0.5
var spawned := false
func _physics_process(delta: float) -> void:
    super._physics_process(delta)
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
    health = FOREST_CATALOG.VITALS.troll.x
    move_speed = FOREST_CATALOG.VITALS.troll.y
    jump_speed = move_speed
    approach_distance = 80.0
    var shape := RectangleShape2D.new()
    shape.size = Vector2(126, 126)
    var collider := get_node("CollisionShape2D") as CollisionShape2D
    collider.shape = shape
    collider.position = Vector2(0,-63)
    var hurt := get_node("WolfHurtbox").get_child(0) as CollisionShape2D
    hurt.shape = shape
    hurt.position = collider.position
    idle_audio.cue = "7_idle"
    _animation("idle")
func _animation(action: String) -> void:
    var actual := "jump" if action == "move" and not is_on_floor() else action
    if not sprite.sprite_frames.has_animation(actual): actual = action
    if sprite.animation != actual or not sprite.is_playing(): sprite.play(actual)
    sprite.speed_scale = 0.5 if actual == "death" else 1.0
    var factor := 1.04 if actual == "attack" else (1.08 if actual == "jump" else 1.0)
    var y := 379.1 if actual == "attack" else (374.2 if actual == "jump" else 376.0)
    sprite.scale = Vector2.ONE * TROLL_SCALE * factor
    sprite.position.y = (y - 428.0) * TROLL_SCALE
func _jump_obstacle(destination: Vector2) -> bool:
    if not is_on_floor() or jump_retry > 0.0 or destination.y >= global_position.y - 40.0: return false
    var direction := signf(destination.x - global_position.x)
    if direction == 0.0 or _solid_above(): return false
    var space := get_world_2d().direct_space_state
    var low := PhysicsRayQueryParameters2D.create(global_position + Vector2(0, -20), global_position + Vector2(direction * 69.0, -20), 1)
    var wall := space.intersect_ray(low)
    if wall.is_empty() or wall.collider.is_in_group("qa_drop_platform"): return false
    var high := PhysicsRayQueryParameters2D.create(global_position + Vector2(0, -135), global_position + Vector2(direction * 69.0, -135), 1)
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
    var ray := PhysicsRayQueryParameters2D.create(global_position + Vector2(0, -131), global_position + Vector2(0, -271), 1)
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
    if absf(target.body.global_position.y - global_position.y) > 48.0: return false
    var c: CollisionShape2D = target.collision
    var size: Vector2 = c.shape.size * c.global_scale.abs()
    var player_rect := Rect2(center-size*0.5,size)
    var box := Rect2(global_position + Vector2(0 if direction > 0 else -TRIGGER,-128), Vector2(TRIGGER,128))
    return box.intersects(player_rect,true) and _sweep_clear(center)
func _begin_attack() -> void:
    sweep_hits.clear()
    spawned = false
    _animation("attack")
    audio.play_cue("7_attack",self)
func _advance_attack(delta: float) -> void:
    var previous := elapsed
    elapsed += delta
    var active_time := maxf(0.0,minf(elapsed,0.7)-maxf(previous,0.5))
    # Thirty native pixels, using the same 0.2-second strike window.
    velocity.x = facing * (60.0 / 0.2) * active_time / delta if delta > 0 else 0
    _status_move_and_slide()
    if not spawned and elapsed >= 0.5:
        spawned = true
        _troll_effect()
    if elapsed >= 0.5 and previous < 0.7:
        var area := Rect2(global_position+Vector2(0 if facing > 0 else -REACH,-112),Vector2(REACH,112))
        for actor in get_tree().get_nodes_in_group("wolf_target_actors"):
            if actor.mode != "alive" or sweep_hits.has(actor.get_instance_id()) or not is_instance_valid(actor.collision): continue
            var c: CollisionShape2D = actor.collision
            var size: Vector2 = c.shape.size*c.global_scale.abs()
            if not area.intersects(Rect2(c.global_position-size*0.5,size),true) or not _sweep_clear(c.global_position): continue
            sweep_hits[actor.get_instance_id()] = true
            if not preload("res://scripts/stage_damage.gd").try_hit(actor, 18.0, true): continue
            var knockback := actor.get_node_or_null("TrollKnockback")
            if knockback: knockback.apply_push(facing)
            audio.play_cue("7_impact",actor.body)
    if elapsed >= 1.2:
        state = "idle"
        cooldown = 1.0
        idle_audio.attack_finished()
func _troll_effect() -> void:
    var frames := SpriteFrames.new()
    frames.set_animation_speed("default",10)
    frames.set_animation_loop("default",false)
    var texture := load("res://assets/monsters/forest_qa/effects/troll_cleave.png") as Texture2D
    for i in range(8):
        var atlas := AtlasTexture.new()
        atlas.atlas = texture
        atlas.region = Rect2(i*64,0,64,64)
        frames.add_frame("default",atlas)
    var fx := AnimatedSprite2D.new()
    fx.name = "TrollCleave"
    fx.sprite_frames = frames
    fx.z_index = 2
    fx.set_meta("monster_effect_owner",get_instance_id())
    sprite.add_child(fx)
    fx.global_position = sprite.global_position + Vector2(facing*72,-10)
    fx.scale = Vector2.ONE * (TROLL_SCALE * 1.5 / sprite.global_scale.x)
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
    audio.play_cue("7_death",self)
