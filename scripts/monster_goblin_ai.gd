extends "res://scripts/monster_treant_ai.gd"
const GOBLIN_SCALE := 2.0 * 34.5 / 84.5
const GOBLIN_REACH := 44.0
const SWING_OFFSET := 20.0
func _physics_process(delta: float) -> void:
    super._physics_process(delta)
    if state == "warning":
        _end_warning()
        state = "attack"
        elapsed = 0.0
        _begin_attack()
func _ready() -> void:
    super._ready()
    health = FOREST_CATALOG.VITALS.goblin.x
    move_speed = FOREST_CATALOG.VITALS.goblin.y
    jump_speed = move_speed
    approach_distance = 55.0
    var shape := RectangleShape2D.new()
    shape.size = Vector2(44, 62)
    var collider := get_node("CollisionShape2D") as CollisionShape2D
    collider.shape = shape
    collider.position = Vector2(0,-31)
    var hurt := get_node("WolfHurtbox").get_child(0) as CollisionShape2D
    hurt.shape = shape
    hurt.position = collider.position
    idle_audio.cue = "9_idle"
    _animation("idle")
func _animation(action: String) -> void:
    var actual := "jump" if action == "move" and not is_on_floor() else action
    if not sprite.sprite_frames.has_animation(actual): actual = action
    if sprite.animation != actual or not sprite.is_playing(): sprite.play(actual)
    sprite.speed_scale = 1.0
    var factor := 1.10 if actual == "jump" else 1.0
    var y := 377.4 if actual == "jump" else 382.0
    sprite.scale = Vector2.ONE * GOBLIN_SCALE * factor
    sprite.position.y = (y - 428.0) * GOBLIN_SCALE
func _inside_bite_trigger(center: Vector2, direction: float) -> bool:
    if not is_instance_valid(target.collision) or target.collision.disabled: return false
    if absf(target.body.global_position.y-global_position.y)>48: return false
    var size: Vector2 = target.collision.shape.size * target.collision.global_scale.abs()
    var reach := GOBLIN_REACH * 0.75
    var box := Rect2(global_position+Vector2(SWING_OFFSET if direction > 0 else -SWING_OFFSET-reach,-52),Vector2(reach,40))
    return box.intersects(Rect2(center-size*0.5,size),true) and _sweep_clear(center)
func _begin_attack() -> void:
    sweep_hits.clear()
    _animation("attack")
    audio.play_cue("9_attack",self)
    _stick_effect()
func _advance_attack(delta: float) -> void:
    var previous := elapsed
    elapsed += delta
    velocity.x = 0
    _status_move_and_slide()
    if elapsed >= 0.3 and previous < 0.5:
        var box := Rect2(global_position + Vector2(SWING_OFFSET if facing > 0 else -SWING_OFFSET-GOBLIN_REACH,-52),Vector2(GOBLIN_REACH,40))
        for actor in get_tree().get_nodes_in_group("wolf_target_actors"):
            if actor.mode != "alive" or sweep_hits.has(actor.get_instance_id()) or not is_instance_valid(actor.collision): continue
            var c: CollisionShape2D = actor.collision
            if c.disabled or not c.shape is RectangleShape2D: continue
            var size: Vector2 = c.shape.size*c.global_scale.abs()
            if not box.intersects(Rect2(c.global_position-size*0.5,size),true) or not _sweep_clear(c.global_position): continue
            sweep_hits[actor.get_instance_id()] = true
            if not preload("res://scripts/stage_damage.gd").try_hit(actor, 6.0, true): continue
            audio.play_cue("9_impact",actor.body)
    if elapsed >= 0.8:
        state = "idle"
        cooldown = 1.0
        idle_audio.attack_finished()
func _stick_effect() -> void:
    var frames := SpriteFrames.new()
    frames.set_animation_speed("default",10)
    frames.set_animation_loop("default",false)
    var texture := load("res://assets/monsters/forest_qa/effects/goblin_stick_swing.png") as Texture2D
    for i in range(8):
        var atlas := AtlasTexture.new()
        atlas.atlas=texture
        atlas.region=Rect2(i*64,0,64,64)
        frames.add_frame("default",atlas)
    var fx := AnimatedSprite2D.new()
    fx.name = "GoblinSwing"
    fx.sprite_frames=frames
    fx.flip_h=facing < 0
    fx.z_index=2
    sprite.add_child(fx)
    fx.global_position=sprite.global_position+Vector2(facing*30,2)
    fx.scale=Vector2.ONE*(GOBLIN_SCALE*1.5/sprite.global_scale.x)
    fx.animation_finished.connect(fx.queue_free)
    fx.play()
func _die() -> void:
    _disable_damage_hitbox()
    if state == "dead": return
    if state == "warning": _end_warning()
    state="dead"
    velocity.x=0
    jump_direction=0
    if is_instance_valid(drop_body): remove_collision_exception_with(drop_body); drop_body=null
    idle_audio.set_process(false)
    if is_instance_valid(idle_audio.idle_player): idle_audio.idle_player.stop()
    _animation("death")
    audio.play_cue("9_death",self)
