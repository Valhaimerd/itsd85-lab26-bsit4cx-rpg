extends "res://scripts/monster_troll_ai.gd"
const MOSS_SCALE := 2.0 * 69.0 / 93.5
const VINE_REACH := 57.0 * MOSS_SCALE * 1.5 * 1.3
const HAND_REACH := 60.0
var vine_origin := Vector2.ZERO
var vine_active := false
var vine_time := 0.0
var vine_sprite: AnimatedSprite2D
const VINE_TIP_PIXELS := [15, 27, 41, 60, 57, 38, 24, 3]
func _ready() -> void:
    super._ready()
    health = FOREST_CATALOG.VITALS.moss_monster.x
    move_speed = FOREST_CATALOG.VITALS.moss_monster.y
    jump_speed = move_speed
    approach_distance = 140.0
    idle_audio.cue = "8_idle"
    _animation("idle")
func _animation(action: String) -> void:
    var actual := "jump" if action == "move" and not is_on_floor() else action
    if not sprite.sprite_frames.has_animation(actual): actual = action
    if sprite.animation != actual or not sprite.is_playing(): sprite.play(actual)
    sprite.speed_scale = 1.4 if actual == "attack" else (0.5 if actual == "death" else 1.0)
    var factor := 0.88 if actual == "attack" else 1.0
    var y := 386.1 if actual == "attack" else (383.0 if actual == "death" else 385.0)
    sprite.scale = Vector2.ONE * MOSS_SCALE * factor
    sprite.position.y = (y - 428.0) * MOSS_SCALE
func _fire_jump_clear(direction: float, speed: float) -> bool:
    var collider := get_node("CollisionShape2D") as CollisionShape2D
    var query := PhysicsShapeQueryParameters2D.new()
    query.shape = collider.shape
    query.collision_mask = 1
    var excluded: Array[RID] = [get_rid()]
    for platform in get_tree().get_nodes_in_group("qa_drop_platform"):
        if platform is CollisionObject2D: excluded.append(platform.get_rid())
    query.exclude = excluded
    var launch := sqrt(2.0 * 1400.0 * 140.0)
    for i in range(1,18):
        var t := float(i) * 0.05
        var foot := global_position + Vector2(direction * speed * t, -launch * t + 700.0 * t * t)
        query.transform = Transform2D(0.0, foot + collider.position)
        if not get_world_2d().direct_space_state.intersect_shape(query, 1).is_empty(): return false
    return true
func _inside_bite_trigger(center: Vector2, direction: float) -> bool:
    if not is_instance_valid(target.collision): return false
    if absf(target.body.global_position.y - global_position.y) > 48.0: return false
    var size: Vector2 = target.collision.shape.size * target.collision.global_scale.abs()
    var hand_x := 55.0 * MOSS_SCALE * 0.88
    var origin := global_position + Vector2(direction * hand_x, (386.1 - 428.0) * MOSS_SCALE + MOSS_SCALE * 0.88 - 18.0)
    var length := (HAND_REACH + VINE_REACH) * 0.75
    var box := Rect2(origin + Vector2(-HAND_REACH if direction > 0 else HAND_REACH - length, -55.0),Vector2(length,83.8))
    return box.intersects(Rect2(center-size*0.5,size),true) and _sweep_clear(center)
func _begin_attack() -> void:
    sweep_hits.clear()
    spawned = false
    vine_active = false
    vine_time = 0.0
    _animation("attack")
    audio.play_cue("8_attack",self)
func _advance_attack(delta: float) -> void:
    if vine_active:
        vine_time += delta
    else:
        elapsed += delta * 1.4
    velocity.x = 0
    _status_move_and_slide()
    if not spawned and elapsed >= 0.7:
        spawned = true
        elapsed = 0.7
        sprite.frame = 7
        sprite.pause()
        vine_active = true
        _vine_effect()
    if vine_active and is_instance_valid(vine_sprite):
        var tip: float = maxf(0.0, float(VINE_TIP_PIXELS[clampi(vine_sprite.frame,0,7)] - 3)) * vine_sprite.scale.x
        var area := Rect2(vine_origin+Vector2(0 if facing > 0 else -tip,-28.8),Vector2(tip,57.6))
        var hand := Rect2(vine_origin + Vector2(-HAND_REACH if facing > 0 else 0.0, -55.0), Vector2(HAND_REACH, 55.0))
        for actor in get_tree().get_nodes_in_group("wolf_target_actors"):
            if actor.mode != "alive" or sweep_hits.has(actor.get_instance_id()) or not is_instance_valid(actor.collision): continue
            var c: CollisionShape2D = actor.collision
            var size: Vector2 = c.shape.size*c.global_scale.abs()
            var player_rect := Rect2(c.global_position-size*0.5,size)
            if not (area.intersects(player_rect,true) or hand.intersects(player_rect,true)) or not _sweep_clear(c.global_position): continue
            sweep_hits[actor.get_instance_id()] = true
            if not preload("res://scripts/stage_damage.gd").try_hit(actor, 14.0, true): continue
            var root_status := actor.get_node_or_null("MossRoot")
            if root_status and actor.mode == "alive": root_status.apply_root()
            audio.play_cue("8_impact",actor.body)
    if elapsed >= 1.2:
        state = "idle"
        cooldown = 3.0
        idle_audio.attack_finished()
func _vine_effect() -> void:
    var frames := SpriteFrames.new()
    frames.set_animation_speed("default",18.0)
    frames.set_animation_loop("default",false)
    var texture := load("res://assets/monsters/forest_qa/effects/moss_monster_vine_whip.png") as Texture2D
    for i in range(8):
        var atlas := AtlasTexture.new()
        atlas.atlas = texture
        atlas.region = Rect2(i*64,0,64,64)
        frames.add_frame("default",atlas)
    var fx := AnimatedSprite2D.new()
    fx.name="MossVine"
    vine_sprite = fx
    fx.sprite_frames=frames
    fx.flip_h=facing < 0
    fx.set_meta("monster_effect_owner",get_instance_id())
    get_parent().add_child(fx)
    var world_scale := MOSS_SCALE * 1.5
    vine_origin = sprite.global_position + Vector2(55.0 * sprite.global_scale.x * facing, sprite.global_scale.y - 18.0)
    fx.scale=Vector2(world_scale * 1.3, world_scale)
    fx.global_position = vine_origin + Vector2(29.0 * fx.scale.x * facing, 0)
    fx.animation_finished.connect(func():
        if state == "attack" and vine_active:
            vine_active = false
            sprite.play("attack")
        fx.queue_free()
    )
    fx.play()
func _die() -> void:
    _disable_damage_hitbox()
    if state == "dead": return
    if state == "warning": _end_warning()
    state="dead"
    vine_active=false
    velocity.x=0
    if is_instance_valid(drop_body): remove_collision_exception_with(drop_body); drop_body=null
    idle_audio.set_process(false)
    if is_instance_valid(idle_audio.idle_player): idle_audio.idle_player.stop()
    _animation("death")
    audio.play_cue("8_death",self)
