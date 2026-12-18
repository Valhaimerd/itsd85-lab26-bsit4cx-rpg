extends CharacterBody2D

const MAGNET_RANGE := 72.0
const MAGNET_SPEED := 300.0
const PICKUP_RANGE := 26.0
const PICKUP_DELAY := 0.6
const LIFETIME := 10.0
const FADE_START := 7.0
const RADIUS := 18.0
const HEAL_SHEET := preload("res://assets/characters/paladin/skills/RENDERED_PALADIN_MACESHIELD_PURGEHEAL_SELF_HEAL.png")
var arena: WeakRef
var recipient: WeakRef
var bounce_count := 0
var collected := false
var pickup_delay := PICKUP_DELAY
var launch_position := Vector2.ZERO
var age := 0.0

func _ready() -> void:
	launch_position = global_position
	collision_layer = 0
	collision_mask = 1
	var shape := CircleShape2D.new()
	shape.radius = RADIUS
	var collider := CollisionShape2D.new()
	collider.shape = shape
	add_child(collider)
	var frames := SpriteFrames.new()
	frames.set_animation_speed("default", 10.0)
	frames.set_animation_loop("default", true)
	var texture := load("res://assets/effects/shared/RENDERED_HEALTH_ORB.png") as Texture2D
	for i in range(8):
		var atlas := AtlasTexture.new()
		atlas.atlas = texture
		atlas.region = Rect2(i * 64, 0, 64, 64)
		frames.add_frame("default", atlas)
	var sprite := AnimatedSprite2D.new()
	sprite.sprite_frames = frames
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.scale = Vector2.ONE * 2.0
	add_child(sprite)
	sprite.play()
	var gradient := Gradient.new()
	gradient.set_color(0, Color.WHITE)
	gradient.set_color(1, Color.TRANSPARENT)
	var light_texture := GradientTexture2D.new()
	light_texture.width = 128
	light_texture.height = 128
	light_texture.fill = GradientTexture2D.FILL_RADIAL
	light_texture.fill_from = Vector2(0.5, 0.5)
	light_texture.fill_to = Vector2(1, 0.5)
	light_texture.gradient = gradient
	var light := PointLight2D.new()
	light.name = "OrbLight"
	light.texture = light_texture
	light.color = Color(1.0, 0.24, 0.18)
	light.energy = 0.4
	light.texture_scale = 0.6
	light.range_item_cull_mask = preload("res://scripts/world_light_layers.gd").ALL
	add_child(light)
	velocity = Vector2(0, -270.0)

func _physics_process(delta: float) -> void:
	var terrain = arena.get_ref() if arena else null
	if not is_instance_valid(terrain): queue_free(); return
	if terrain.has_meta("stage_cinematic_subject") or terrain.has_meta("stage_encounter_ended"):
		return
	age += delta
	if age >= LIFETIME:
		queue_free()
		return
	var visibility := clampf((LIFETIME - age) / (LIFETIME - FADE_START), 0.0, 1.0)
	self_modulate.a = visibility
	get_node("OrbLight").energy = 0.4 * visibility
	pickup_delay = maxf(0.0, pickup_delay - delta)
	var player = recipient.get_ref() if recipient else terrain.active
	if terrain.get("lan_managed"):
		var match_node: Node = terrain.get_node_or_null("LanMatch")
		if is_instance_valid(match_node):
			player = match_node.nearest_injured(global_position)
	if pickup_delay <= 0.0 and is_instance_valid(player) and player.mode == "alive" and player.test_health < player.max_health:
		var destination: Vector2 = player.body.global_position + Vector2(0, -45)
		var offset := destination - global_position
		if offset.length() <= PICKUP_RANGE:
			if not collected:
				collected = true
				player.test_health = minf(player.max_health, player.test_health + 0.1 * player.max_health)
				show_heal_effect(player.body)
				queue_free()
			return
		if offset.length() <= MAGNET_RANGE:
			velocity = offset.normalized() * MAGNET_SPEED
			move_and_slide()
			return
	velocity.x = 0.0
	velocity.y += 900.0 * delta
	move_and_slide()
	if is_on_floor():
		if bounce_count < 3:
			velocity.y = [-95.0, -55.0, -25.0][bounce_count]
			bounce_count += 1
		else:
			velocity.y = 0.0

static func show_heal_effect(body: CharacterBody2D) -> void:
	var frames := SpriteFrames.new()
	frames.set_animation_speed("default", 10.0)
	frames.set_animation_loop("default", false)
	for i in range(8):
		var region := AtlasTexture.new()
		region.atlas = HEAL_SHEET
		region.region = Rect2(i * 64, 0, 64, 64)
		frames.add_frame("default", region)
	var effect := AnimatedSprite2D.new()
	effect.name = "HealthOrbHealEffect"
	effect.sprite_frames = frames
	effect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	effect.scale = Vector2.ONE * 2.0
	effect.position = Vector2(0, -52)
	body.add_child(effect)
	effect.animation_finished.connect(effect.queue_free)
	effect.play()
