extends "res://scripts/monster_wolf_ai.gd"

const MUSHROOM_SCALE := 2.0 * 23.0 / 63.5
# Each pose uses its tuned scale and feet offset before applying the common scale.
const IDLE_POSE := Vector2(1.0, -30.0)
const ACTION_POSES := {
	&"move": Vector2(0.8, -41.9),
	&"attack": Vector2(1.04, -30.2),
	&"death": Vector2(1.0, -51.6),
	&"jump": Vector2(1.1, -50.6),
}
const BURST_RADIUS := 64.0
const BURST_CENTER := Vector2(0, -64)
var burst_hits: Dictionary = {}
var burst_emitted := false

func _ready() -> void:
	super._ready()
	health = FOREST_CATALOG.VITALS.mushroom_folk.x
	move_speed = FOREST_CATALOG.VITALS.mushroom_folk.y
	jump_speed = move_speed
	var shape := RectangleShape2D.new()
	shape.size = Vector2(36, 42)
	var body_shape := get_node("CollisionShape2D") as CollisionShape2D
	body_shape.shape = shape
	body_shape.position = Vector2(0, -21)
	var hurt := get_node("WolfHurtbox").get_child(0) as CollisionShape2D
	var cap := RectangleShape2D.new()
	cap.size = Vector2(36, 26)
	hurt.shape = cap
	hurt.position = Vector2(0, -30)
	var stem := CollisionShape2D.new()
	stem.name = "Stem"
	var stem_shape := RectangleShape2D.new()
	stem_shape.size = Vector2(16, 16)
	stem.shape = stem_shape
	stem.position = Vector2(0, -8)
	get_node("WolfHurtbox").add_child(stem)
	idle_audio.cue = "5_idle"
	_animation("idle")

func _animation(action: String) -> void:
	var actual := "jump" if action == "move" and not is_on_floor() else action
	if not sprite.sprite_frames.has_animation(actual): actual = action
	if sprite.animation != actual or not sprite.is_playing(): sprite.play(actual)
	sprite.speed_scale = 1.0
	var pose: Vector2 = ACTION_POSES.get(actual, IDLE_POSE)
	sprite.scale = Vector2.ONE * MUSHROOM_SCALE * pose.x
	sprite.position.y = pose.y * MUSHROOM_SCALE

func _inside_bite_trigger(_center: Vector2, _direction: float) -> bool:
	return false

func get_damage_bounds() -> Rect2:
	var bounds := Rect2()
	for part in get_node("WolfHurtbox").get_children():
		if not part is CollisionShape2D or part.disabled or not part.shape is RectangleShape2D: continue
		var size: Vector2 = part.shape.size * part.global_scale.abs()
		var rect := Rect2(part.global_position - size * 0.5, size)
		bounds = rect if bounds.size == Vector2.ZERO else bounds.merge(rect)
	return bounds

func _hold_attack_range(diff: Vector2) -> bool:
	if not is_on_floor() or not is_instance_valid(target.collision) or target.collision.disabled: return false
	var shape := target.collision.shape as RectangleShape2D
	if shape == null: return false
	var target_size: Vector2 = shape.size * target.collision.global_scale.abs()
	var player_rect := Rect2(target.collision.global_position - target_size * 0.5, target_size)
	var own_rect := Rect2()
	var contact := false
	for own in get_node("WolfHurtbox").get_children():
		if not own is CollisionShape2D or own.disabled or not own.shape is RectangleShape2D: continue
		var own_size: Vector2 = own.shape.size * own.global_scale.abs()
		var part := Rect2(own.global_position - own_size * 0.5, own_size)
		own_rect = part if own_rect.size == Vector2.ZERO else own_rect.merge(part)
		contact = contact or part.intersects(player_rect, true)
	if contact and cooldown <= 0.0:
		state = "attack"
		elapsed = 0.0
		velocity.x = 0.0
		_begin_attack()
		return true
	# Leave a ten-native-pixel gap between body rectangles.
	if absf(diff.y) < 48.0 and absf(player_rect.get_center().x - own_rect.get_center().x) <= (own_rect.size.x + target_size.x) * 0.5 + 20.0:
		velocity.x = 0.0
		_animation("idle")
		sprite.pause()
		return true
	approach_distance = (own_rect.size.x + target_size.x) * 0.5 + 20.0
	return false

func _begin_attack() -> void:
	burst_hits.clear()
	burst_emitted = false
	_animation("attack")
	audio.play_cue("5_attack", self)

func _advance_attack(delta: float) -> void:
	var previous := elapsed
	elapsed += delta
	velocity.x = 0.0
	_status_move_and_slide()
	if not burst_emitted and elapsed >= 0.5:
		burst_emitted = true
		_burst_effect()
	if elapsed >= 0.5 and previous < 0.8:
		var center := global_position + BURST_CENTER
		for actor in get_tree().get_nodes_in_group("wolf_target_actors"):
			if actor.mode != "alive" or burst_hits.has(actor.get_instance_id()) or not is_instance_valid(actor.collision): continue
			var c: CollisionShape2D = actor.collision
			if c.disabled or not c.shape is RectangleShape2D: continue
			var half: Vector2 = c.shape.size * c.global_scale.abs() * 0.5
			var rel: Vector2 = c.global_position - center
			var nearest := Vector2(clampf(0.0, rel.x - half.x, rel.x + half.x), clampf(0.0, rel.y - half.y, rel.y + half.y))
			if nearest.length_squared() > BURST_RADIUS * BURST_RADIUS or not _burst_clear(center, center + nearest): continue
			burst_hits[actor.get_instance_id()] = true
			if not preload("res://scripts/stage_damage.gd").try_hit(actor, 9.0, true): continue
			if actor.mode == "alive":
				var poison := actor.get_node_or_null("MonsterQAPoison")
				if poison: poison.apply_poison()
			audio.play_cue("5_impact", actor.body)
	if elapsed >= 1.2:
		state = "idle"
		cooldown = 8.0
		idle_audio.attack_finished()

func _burst_clear(origin: Vector2, point: Vector2) -> bool:
	var ray := PhysicsRayQueryParameters2D.create(origin, point, 1 | 32)
	var excluded: Array[RID] = []
	for i in range(16):
		ray.exclude = excluded
		var result := get_world_2d().direct_space_state.intersect_ray(ray)
		if result.is_empty(): return true
		if not result.collider.is_in_group("qa_drop_platform"): return false
		excluded.append(result.rid)
	return false

func _burst_effect() -> void:
	var texture := load("res://assets/monsters/forest_qa/effects/mushroom_folk_spore_burst.png") as Texture2D
	var frames := SpriteFrames.new()
	frames.set_animation_speed("default", 10.0)
	frames.set_animation_loop("default", false)
	for i in range(8):
		var atlas := AtlasTexture.new()
		atlas.atlas = texture
		atlas.region = Rect2(i * 64, 0, 64, 64)
		frames.add_frame("default", atlas)
	var fx := AnimatedSprite2D.new()
	fx.sprite_frames = frames
	fx.z_index = 2
	fx.set_meta("monster_effect_owner", get_instance_id())
	get_parent().add_child(fx)
	fx.global_position = global_position + BURST_CENTER
	# Match the 64-pixel effect canvas to the damage circle's diameter.
	fx.scale = Vector2.ONE * (BURST_RADIUS * 2.0 / 64.0)
	fx.animation_finished.connect(fx.queue_free)
	fx.play()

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
	audio.play_cue("5_death", self)
