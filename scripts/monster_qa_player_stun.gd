extends Node
const PUSH_DURATION := 0.15
var remaining := 0.0
var push_remaining := 0.0
var push_direction := 1.0
var halo: AnimatedSprite2D
func apply_stun(direction: float) -> void:
    var actor = get_parent()
    actor.cancel_skill()
    actor.transition = ""
    remaining = 1.0
    push_remaining = PUSH_DURATION
    push_direction = direction
    if is_instance_valid(halo): return
    var frames := SpriteFrames.new()
    frames.set_animation_speed("default",10)
    frames.set_animation_loop("default",true)
    var texture := load("res://assets/characters/paladin/skills/RENDERED_PALADIN_MACESHIELD_STUN_LOOP_WHITE_V1.png") as Texture2D
    for i in range(10):
        var atlas := AtlasTexture.new()
        atlas.atlas = texture
        atlas.region = Rect2(i*64,0,64,64)
        frames.add_frame("default",atlas)
    halo = AnimatedSprite2D.new()
    halo.sprite_frames = frames
    halo.scale *= 1.4
    halo.position = Vector2(0,-90)
    actor.body.add_child(halo)
    halo.play()
func clear_stun() -> void:
    remaining = 0
    push_remaining = 0
    if is_instance_valid(halo): halo.queue_free()
    halo = null
func advance(delta: float) -> bool:
    var actor = get_parent()
    if remaining <= 0: return false
    if actor.mode != "alive": clear_stun(); return false
    remaining = maxf(0,remaining-delta)
    if push_remaining > 0:
        var before := push_remaining / PUSH_DURATION
        var portion := minf(delta, push_remaining)
        push_remaining -= portion
        var after := push_remaining / PUSH_DURATION
        actor.body.velocity.x = push_direction * 102.4 * (before * before - after * after) / delta
    else: actor.body.velocity.x = 0
    actor.body.velocity.y += 1400.0*delta
    actor.body.move_and_slide()
    if remaining <= 0: clear_stun()
    return true
