extends "res://scripts/characters/rogue/rogue_skill_qa.gd"

const FIRE_RANGE := 720.0
const METEOR_RADIUS := 130.0
const METEOR_SPACING := 65.0
const FIREBALL_RADIUS := 48.0
const FIREBALL_IMPACT_PEAK_WIDTH := 38.0
const BREATH_RANGE := 360.0
const BREATH_HALF_ANGLE := 0.30
const BREATH_DURATION := 4.0
const BREATH_TICK_INTERVAL := 0.25
# Peak opaque explosion bounds span 48 pixels in the approved 64px cell.
const METEOR_EXPLOSION_PEAK_WIDTH := 48.0
const FIRE_PREP := 0.8
const FIRE_RECOVERY := 0.45
const WALL_COOLDOWN := 12.0
const FIRE_EFFECT := preload("res://scripts/fire_test_effect.gd")
const AREA_PROJECTILE_TERRAIN := preload("res://scripts/area_projectile_terrain.gd")
const BURN_SOURCES := &"fire_mage_burn_sources"

@export var scorching_flames_equipped := true

var wall_window := 0.0
var wall_remaining := 0
var wall_cast_active := false
var walls: Array[Node] = []
var fire_fx: AnimatedSprite2D
var fire_target := Vector2.ZERO
var fire_target_valid := false
var fire_direction := Vector2.RIGHT
var fire_fan_tick := 0.0
var fire_emission_timer := 0.0
var fire_emission_index := 0
var meteor_jobs: Array[Dictionary] = []
var fire_status: Dictionary = {}
var fire_queue := -1
var fire_queue_order := -1
var fast_wall := false
var blocked_test_projectiles := 0

func _ready() -> void:
	var indicator_material := CanvasItemMaterial.new()
	indicator_material.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = indicator_material
	super._ready()
	add_to_group(BURN_SOURCES)
	var data: Dictionary = CLASS_CATALOG.skill_manifest(&"fire_mage")
	skill_assets = data.assets
	skill_icons = data.icons
	select_character(5)
	var body_palette := ShaderMaterial.new()
	body_palette.shader = preload("res://scripts/characters/fire_mage/fire_mage_body_palette.gdshader")
	current.material = body_palette
	current.light_mask = preload("res://scripts/world_light_layers.gd").FIRE_MAGE_BODY
	body.position = Vector2(410, 560)
	for i in range(NAMES.size()):
		if sprites[i] != null:
			sprites[i].visible = i == 5
	_add_body_cast("cast_enter", [0, 1], 8.0, false)
	_add_body_cast("cast_hold", [2, 3, 4, 5, 6, 7], 6.0, true)
	_add_skill_animation(current.sprite_frames, "cast_release")
	aim_pointer.length = BREATH_RANGE
	aim_pointer.cone_half_angle = BREATH_HALF_ANGLE
	aim_pointer.z_index = 0
	aim_pointer.queue_redraw()
	skill_note = "Fire Mage QA: temporary values"

func _exit_tree() -> void:
	_clear_burning()
	super._exit_tree()

func _input(event: InputEvent) -> void:
	if stage_character_index >= 0:
		return
	var stun = get_node_or_null("MonsterQAStun")
	if stun and stun.remaining > 0.0:
		if event is InputEventKey and event.pressed and event.physical_keycode == KEY_R:
			stun.clear_stun()
		else:
			return
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_O:
		var effect = FIRE_EFFECT.new()
		add_child(effect)
		effect.launch(self, "hostile_test", body.global_position + Vector2(420, -45), Vector2.LEFT)
		skill_note = "Hostile test projectile launched"
		return
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_R:
		var root_status = get_node_or_null("MossRoot")
		if root_status: root_status.clear_root(); root_status.immunity = 0.0
		var knockback = get_node_or_null("TrollKnockback")
		if knockback: knockback.remaining = 0.0
		cancel_skill()
		for cue in class_audio.cues:
			class_audio.stop_cue(cue)
		wall_window = 0.0
		wall_remaining = 0
		wall_cast_active = false
		skill_cooldowns = [0.0, 0.0, 0.0, 0.0]
		meteor_jobs.clear()
		for wall in walls.duplicate():
			if is_instance_valid(wall):
				wall.queue_free()
		walls.clear()
		for child in get_children():
			if child.get_script() == FIRE_EFFECT:
				child.queue_free()
			elif child.is_in_group("fire_breath_particles"):
				child.queue_free()
		_clear_burning()
		blocked_test_projectiles = 0
	super._input(event)

func _add_body_cast(action: String, indices: Array, fps: float, looping: bool) -> void:
	var frames := current.sprite_frames
	var texture := load(skill_assets.cast_sheet.path) as Texture2D
	frames.add_animation(action)
	frames.set_animation_speed(action, fps)
	frames.set_animation_loop(action, looping)
	for index in indices:
		var atlas := AtlasTexture.new()
		atlas.atlas = texture
		atlas.region = Rect2(index * 64, 0, 64, 64)
		frames.add_frame(action, atlas)

func _swap_effect(sprite: AnimatedSprite2D, action: String) -> void:
	var frames := SpriteFrames.new()
	frames.remove_animation("default")
	_add_skill_animation(frames, action)
	sprite.sprite_frames = frames
	sprite.play(action)

func target_range_for_skill(_slot: int) -> float:
	return FIRE_RANGE

func _cancel_unreleased_basic() -> bool:
	return _control_pressed("qa_crouch")

func _release_daggers(_aim: Vector2) -> void:
	_class_cue("staff_swing")
	var motion := _play_effect_at("basic_motion", body.global_position + Vector2(facing * 32, -52))
	motion.scale *= 1.5
	for enemy in get_tree().get_nodes_in_group("rogue_test_enemies"):
		var enemy_visible: bool = not enemy.has_method("_clear_line") or enemy._clear_line(body.global_position + Vector2(0, -30))
		if enemy_visible and preload("res://scripts/class_hit_knockback.gd").overlaps(body, enemy, facing, 20, 80, -60, 0) and _combat_hit(enemy, BASE_STATS.PHYSICAL_DAMAGE[selected]):
			preload("res://scripts/class_hit_knockback.gd").push(enemy, facing, BASE_STATS.STAFF_STRIKE_KNOCKBACK)
			_class_cue("staff_hit", enemy.global_position)
			var impact := _play_effect_at("basic_impact", enemy.global_position + Vector2(0, -48))
			impact.scale *= 1.5

func _physics_process(delta: float) -> void:
	_advance_wall_window(delta)
	_advance_meteors(delta)
	_advance_fire_status(delta)
	var stun = get_node_or_null("MonsterQAStun")
	if stun and stun.advance(delta):
		_update_camera_and_pointer(delta)
		return
	var root_status = get_node_or_null("MossRoot")
	var rooted: bool = root_status != null and root_status.remaining > 0.0 and mode == "alive"
	var before: Vector2 = body.global_position
	var vertical_before: float = body.velocity.y
	super._physics_process(delta)
	if rooted:
		body.global_position.x = before.x
		body.velocity.x = 0.0
		if vertical_before >= 0.0 and body.velocity.y < 0.0: body.velocity.y = 0.0
		dash_left = 0.0
	var knockback = get_node_or_null("TrollKnockback")
	if knockback: knockback.advance(delta)

func _get_move_speed() -> float:
	var slow = get_node_or_null("MonsterQASlow")
	return super._get_move_speed() * (slow.multiplier() if slow else 1.0)

func _advance_wall_window(delta: float) -> void:
	if wall_window > 0.0:
		wall_window = maxf(0.0, wall_window - delta)
		if wall_window == 0.0:
			wall_remaining = 0
			if active_slot == 3 and fast_wall:
				cancel_skill()
	if wall_cast_active and wall_window == 0.0 and walls.is_empty():
		wall_cast_active = false
		skill_cooldowns[3] = WALL_COOLDOWN

func _eligible(slot: int) -> bool:
	if slot == 3 and wall_cast_active:
		return wall_window > 0.0 and wall_remaining > 0 and mode == "alive" and not previewing and not crouched and not _control_pressed("qa_crouch") and body.is_on_floor()
	return super._eligible(slot)

func _handle_skill_input(delta: float) -> void:
	for slot in range(4):
		var action: String = SKILL_ACTIONS[slot]
		var held := _control_pressed(action)
		var pressed := _control_just_pressed(action)
		var released := _control_just_released(action)
		if not held and not released:
			suppressed_slots[slot] = false
		if pressed:
			press_serial += 1
			press_order[slot] = press_serial
			aiming_slots[slot] = true
			keyboard_cursor_active[slot] = false
			if not suppressed_slots[slot] and _eligible(slot):
				if transition == "" and active_slot < 0:
					_begin_fire(slot)
				elif _fire_remaining() <= 0.2 and press_order[slot] > fire_queue_order:
					fire_queue = slot
					fire_queue_order = press_order[slot]
		elif held and not suppressed_slots[slot] and _eligible(slot) and transition != "" and _fire_remaining() <= 0.2 and press_order[slot] > fire_queue_order:
			fire_queue = slot
			fire_queue_order = press_order[slot]
		if held and active_slot == slot and slot in [2, 3]:
			_update_fire_target(slot, delta)
		if released:
			aiming_slots[slot] = false
			if fire_queue == slot:
				fire_queue = -1
				fire_queue_order = -1
			if active_slot == slot and transition == "rogue_fire_aim":
				_release_fire(slot)
			skill_aim[slot] = Vector2.ZERO
			skill_world[slot] = Vector2.ZERO
	if transition == "" and active_slot < 0 and fire_queue >= 0:
		var slot := fire_queue
		fire_queue = -1
		fire_queue_order = -1
		if _eligible(slot) and _control_pressed(SKILL_ACTIONS[slot]):
			_begin_fire(slot)

func _fire_remaining() -> float:
	if transition == "rogue_fire_recovery":
		return maxf(0.0, FIRE_RECOVERY - skill_time)
	if transition == "rogue_fire_fan":
		return maxf(0.0, BREATH_DURATION - skill_time)
	if transition == "attack" and current.is_playing():
		var fps := current.sprite_frames.get_animation_speed(current.animation) * absf(current.speed_scale)
		if fps > 0:
			return (current.sprite_frames.get_frame_count(current.animation) - current.frame - current.frame_progress) / fps
	return INF

func _begin_fire(slot: int) -> void:
	active_slot = slot
	skill_time = 0.0
	fast_wall = slot == 3 and wall_window > 0.0
	skill_duration = 0.0 if fast_wall else FIRE_PREP
	transition = "rogue_fire_aim"
	fire_target_valid = false
	fire_target = body.global_position + Vector2(facing * 120, -40)
	if fast_wall:
		current.play("cast_hold")
	if not fast_wall:
		_class_cue("formation")
		current.play("cast_enter")
		var names := ["fireball_formation", "breath_formation", "meteor_formation", "wall_mini_formation"]
		fire_fx = _make_effect(names[slot])
		body.add_child(fire_fx)
		fire_fx.global_position = _staff_tip_global() + Vector2(0, -4)
		fire_fx.play(names[slot])
		if slot == 1:
			_position_breath_formation()
		skill_progress_started.emit(skill_icons[["Fireball", "Fire Breath", "Meteor", "Wall of Flames"][slot]].path, SKILL_ACTIONS[slot])
	skill_note = "Preparing " + ["Fireball", "Fire Breath", "Meteor", "Wall of Flames"][slot]

func _release_fire(slot: int) -> void:
	var cast_ready := fast_wall or skill_time >= skill_duration
	if not fast_wall:
		skill_progress_finished.emit(minf(skill_time / FIRE_PREP, 1.0), cast_ready)
	if not cast_ready or (slot in [2, 3] and not fire_target_valid):
		if not fast_wall:
			class_audio.stop_cue("formation")
		_clear_fire_fx()
		active_slot = -1
		transition = ""
		current.play("idle")
		skill_note = "Cast cancelled"
		return
	var direction := _input_direction(slot)
	fire_direction = direction if direction.length() > 0.1 else Vector2(facing, 0)
	if slot in [2, 3] and absf(fire_target.x - body.global_position.x) > 0.1:
		fire_direction = Vector2(signf(fire_target.x - body.global_position.x), 0)
	if absf(fire_direction.x) > 0.1:
		facing = 1 if fire_direction.x > 0 else -1
		current.flip_h = facing < 0
	_clear_fire_fx()
	if slot == 3 and not _place_wall(fire_target):
		active_slot = -1
		transition = ""
		current.play("idle")
		skill_note = "Wall placement blocked"
		return
	if not fast_wall:
		_class_cue("release")
	if slot == 0:
		var effect = FIRE_EFFECT.new()
		add_child(effect)
		effect.launch(self, "fireball", _staff_tip_global(), fire_direction)
		_queue_action_cooldown(slot, 2.0)
	elif slot == 1:
		transition = "rogue_fire_fan"
		_class_cue("fire_breath")
		skill_time = 0.0
		fire_fan_tick = 0.0
		fire_emission_timer = 0.0
		fire_emission_index = 0
		current.play("cast_hold")
		return
	elif slot == 2:
		_play_effect_at("meteor_release_shatter", _staff_tip_global() + Vector2(0, -4))
		var approach := signf(fire_target.x - body.global_position.x)
		if approach == 0.0:
			approach = float(facing)
		for i in range(3):
			meteor_jobs.append({"delay": i * 0.35, "target": fire_target + Vector2((i - 1) * METEOR_SPACING, 0), "approach": approach})
		_queue_action_cooldown(slot, 12.0)
	else:
		_class_cue("wall", fire_target)
		if not fast_wall:
			_play_effect_at("wall_mini_release", _staff_tip_global() + Vector2(0, -4))
	current.play("cast_release", 0.8 / FIRE_RECOVERY)
	transition = "rogue_fire_recovery"
	skill_time = 0.0

func _step_skill(delta: float) -> void:
	if not transition.begins_with("rogue_fire_"):
		super._step_skill(delta)
		return
	skill_time += delta * (1.0 if transition == "rogue_fire_fan" else animation_rate)
	if not body.is_on_floor():
		body.velocity.y += GRAVITY * delta
	body.velocity.x = 0.0
	body.move_and_slide()
	if transition == "rogue_fire_aim":
		if active_slot in [2, 3] and fire_target_valid:
			_face_aim_direction(fire_target - body.global_position)
		elif active_slot in [0, 1]:
			_face_aim_direction(_input_direction(active_slot))
		if not fast_wall:
			if is_instance_valid(fire_fx):
				fire_fx.global_position = _staff_tip_global() + Vector2(0, -4)
				fire_fx.flip_h = facing < 0
				if active_slot == 1:
					_position_breath_formation()
			skill_progress_changed.emit(minf(skill_time / FIRE_PREP, 1.0))
			if skill_time >= 0.25 and current.animation == "cast_enter":
				current.play("cast_hold")
			if skill_time >= FIRE_PREP and is_instance_valid(fire_fx):
				var holds := ["fireball_hold", "breath_hold", "meteor_hold", "wall_mini_hold"]
				if fire_fx.animation != holds[active_slot]:
					_swap_effect(fire_fx, holds[active_slot])
					if active_slot == 1:
						_position_breath_formation()
	elif transition == "rogue_fire_fan":
		fire_emission_timer -= delta
		if fire_emission_timer <= 0.0 and skill_time < BREATH_DURATION:
			fire_emission_timer += 0.045
			_emit_breath_flame()
		fire_fan_tick -= delta
		if fire_fan_tick <= 0.0:
			fire_fan_tick += BREATH_TICK_INTERVAL
			var origin := _staff_tip_global()
			for enemy in get_tree().get_nodes_in_group("rogue_test_enemies"):
				var center := _enemy_bounds(enemy).get_center()
				var hurtboxes := preload("res://scripts/combat_hurtbox.gd").rectangles(enemy, Rect2(center, Vector2.ZERO))
				if hurtboxes.any(func(rect: Rect2): return preload("res://scripts/combat_hurtbox.gd").overlaps_fan(rect, origin, fire_direction, BREATH_RANGE, BREATH_HALF_ANGLE)):
					if _fire_skill_hit(enemy, 4.0):
						_push_breath_enemy(enemy, center - origin)
		if skill_time >= BREATH_DURATION:
			_finish_fan()
	elif transition == "rogue_fire_recovery" and skill_time >= FIRE_RECOVERY:
		active_slot = -1
		transition = ""
		current.play("idle")

func _finish_fan() -> void:
	skill_cooldowns[1] = 6.0
	class_audio.fade_cue("fire_breath", 0.3)
	_clear_fire_fx()
	active_slot = -1
	transition = ""
	current.play("idle")

func _clear_fire_fx() -> void:
	if is_instance_valid(fire_fx):
		fire_fx.queue_free()
	fire_fx = null

func _position_breath_formation() -> void:
	# The hold's visible source is two native pixels right of the formation's.
	var source_x := 25.0 if fire_fx.animation == "breath_hold" else 23.0
	fire_fx.flip_h = facing < 0
	fire_fx.global_position = _staff_tip_global() + Vector2(facing * (32.0 - source_x) * fire_fx.scale.x, -4)

func _emit_breath_flame() -> void:
	var animation_name := "breath_flame_%d" % (fire_emission_index % 4 + 1)
	var direction := fire_direction.rotated(randf_range(-BREATH_HALF_ANGLE, BREATH_HALF_ANGLE))
	fire_emission_index += 1
	var flame := _make_effect(animation_name)
	add_child(flame)
	flame.add_to_group("fire_breath_particles")
	flame.global_position = _staff_tip_global()
	flame.rotation = direction.angle()
	flame.animation_finished.connect(flame.queue_free)
	flame.play(animation_name)
	flame.create_tween().tween_property(flame, "global_position", flame.global_position + direction * randf_range(BREATH_RANGE * 0.85, BREATH_RANGE), 0.8)

func _push_breath_enemy(enemy: Node2D, difference: Vector2) -> void:
	if not preload("res://scripts/class_hit_knockback.gd").can_displace(enemy):
		return
	var side := signf(difference.x) if absf(difference.x) > 0.1 else signf(fire_direction.x)
	if side == 0.0:
		return
	if enemy is CharacterBody2D:
		preload("res://scripts/class_hit_knockback.gd").push(enemy, side, 6.0, 0.2)
		return
	var origin := _enemy_bounds(enemy).get_center()
	var query := PhysicsRayQueryParameters2D.create(origin, origin + Vector2(side * 12.0, 0), 1 | 8)
	query.collide_with_areas = true
	if get_world_2d().direct_space_state.intersect_ray(query).is_empty():
		enemy.global_position.x += side * 12.0

func _staff_tip_global() -> Vector2:
	var tip := Vector2(57, 30)
	if current.animation == "cast_enter":
		tip = Vector2(56 if current.frame == 0 else 57, 29)
	elif current.animation == "cast_release":
		var release_tips := [Vector2(54, 27), Vector2(53, 27), Vector2(55, 27), Vector2(58, 26), Vector2(56, 27), Vector2(54, 27), Vector2(54, 28), Vector2(54, 27)]
		tip = release_tips[clampi(current.frame, 0, release_tips.size() - 1)]
	var local := tip - Vector2(32, 32) + current.offset
	if current.flip_h:
		local.x = -local.x
	return current.to_global(local)

func cancel_skill() -> void:
	fire_queue = -1
	fire_queue_order = -1
	if transition == "rogue_fire_aim" and not fast_wall:
		class_audio.stop_cue("formation")
		skill_progress_finished.emit(minf(skill_time / FIRE_PREP, 0.99), false)
	if transition == "rogue_fire_fan":
		_finish_fan()
	_clear_fire_fx()
	super.cancel_skill()

func cancel_skill_gesture(slot: int) -> void:
	if active_slot >= 0 and active_slot != slot:
		if fire_queue == slot:
			fire_queue = -1
			fire_queue_order = -1
		aiming_slots[slot] = false
		suppressed_slots[slot] = true
	else:
		cancel_skill()

func _animation_looped(sprite: AnimatedSprite2D) -> void:
	super._animation_looped(sprite)
	if sprite == current and not previewing and transition == "attack":
		basic_elapsed = 0.0
		basic_released = false

func _animation_finished(sprite: AnimatedSprite2D) -> void:
	if sprite == current and transition == "attack" and fire_queue >= 0:
		transition = ""
		current.play("idle")
		return
	super._animation_finished(sprite)

func _update_fire_target(slot: int, delta: float) -> void:
	var origin := body.global_position + Vector2(0, -40)
	var axis := Vector2(_control_axis("qa_aim_left", "qa_aim_right"), _control_axis("qa_aim_up", "qa_aim_down"))
	var point := skill_world[slot]
	if skill_aim[slot].length() <= 12.0:
		if axis.length() > 0.2:
			if not keyboard_cursor_active[slot]:
				keyboard_cursor[slot] = origin
				keyboard_cursor_active[slot] = true
			keyboard_cursor[slot] = origin + (keyboard_cursor[slot] + axis.normalized() * 450.0 * delta - origin).limit_length(FIRE_RANGE)
		point = keyboard_cursor[slot] if keyboard_cursor_active[slot] else origin + Vector2(facing * 100, 0)
	fire_target = origin + (point - origin).limit_length(FIRE_RANGE)
	fire_target_valid = true
	if slot in [2, 3]:
		var space := get_world_2d().direct_space_state
		var hit: Dictionary
		if slot == 2:
			hit = AREA_PROJECTILE_TERRAIN.landing_surface(space, fire_target)
		else:
			var query := PhysicsRayQueryParameters2D.create(fire_target, fire_target + Vector2(0, 600), 1)
			hit = space.intersect_ray(query)
		fire_target_valid = not hit.is_empty() and origin.distance_to(hit.position) <= FIRE_RANGE
		if fire_target_valid:
			fire_target = hit.position
			if slot == 3 and _wall_overlaps(fire_target):
				fire_target_valid = false

func _update_camera_and_pointer(delta: float) -> void:
	if not _uses_local_aim():
		return
	var desired := Vector2(clampf(body.global_position.x, _camera_min_x(), _camera_max_x()), _camera_base_y())
	target_cursor.visible = false
	range_preview.visible = false
	area_preview.visible = false
	powder_guide.visible = false
	aim_pointer.visible = false
	if transition == "rogue_fire_aim":
		_style_skill_guides(active_slot, [target_cursor, range_preview, area_preview, powder_guide, aim_pointer])
		if active_slot in [2, 3]:
			target_cursor.show_at(fire_target, not fire_target_valid)
			if active_slot == 3:
				range_preview.show_area(body.global_position + Vector2(0, -40), FIRE_RANGE)
			elif fire_target_valid:
				area_preview.show_landing_span(fire_target, METEOR_SPACING + METEOR_RADIUS)
			var lead := fire_target - body.global_position
			desired.x = clampf(desired.x + lead.x * 0.7, _camera_min_x(), _camera_max_x())
			desired.y = clampf(desired.y + lead.y * 0.7, (848.0 if stage_character_index >= 0 else 0.0), (1448.0 if stage_character_index >= 0 else 600.0))
		elif active_slot == 0:
			var direction := _input_direction(active_slot)
			if direction == Vector2.ZERO:
				direction = Vector2(facing, 0)
			powder_guide.visible = true
			var excluded: Array[RID] = AREA_PROJECTILE_TERRAIN.one_way_exclusions(self)
			powder_guide.update_trajectory(get_world_2d().direct_space_state, _staff_tip_global(), direction * FIRE_EFFECT.FIREBALL_SPEED, 0.0, FIRE_EFFECT.FIREBALL_LIFETIME, 1.0 / Engine.physics_ticks_per_second, excluded, 1 | 4, 1, FIRE_EFFECT.FIREBALL_COLLISION.trace)
			if powder_guide.impact_found:
				area_preview.show_area(powder_guide.impact_position, FIREBALL_RADIUS)
		else:
			var direction := _input_direction(active_slot)
			if direction == Vector2.ZERO:
				direction = Vector2(facing, 0)
			aim_pointer.visible = true
			aim_pointer.global_position = _staff_tip_global()
			aim_pointer.rotation = direction.angle()
	$Camera2D.global_position = $Camera2D.global_position.lerp(desired + (get_meta("stage_camera_pan", Vector2.ZERO) if stage_character_index >= 0 else Vector2.ZERO), 1.0 - exp(-6.0 * delta))
	queue_redraw()

func _draw() -> void:
	if not _uses_local_aim():
		return
	if transition == "rogue_fire_aim" and active_slot == 3:
		var base := to_local(fire_target)
		var boundary := _skill_indicator_color(3, Color(1.0, 0.78, 0.34, 0.9))
		var damage_boundary := _skill_indicator_color(3, Color(1.0, 0.35, 0.15, 0.65))
		draw_rect(Rect2(base + Vector2(-FIRE_EFFECT.WALL_WIDTH * 0.5, -FIRE_EFFECT.WALL_HEIGHT), Vector2(FIRE_EFFECT.WALL_WIDTH, FIRE_EFFECT.WALL_HEIGHT)), boundary, false, 2.0)
		draw_rect(Rect2(base + Vector2(-FIRE_EFFECT.WALL_DAMAGE_HALF_WIDTH, -FIRE_EFFECT.WALL_HEIGHT), Vector2(FIRE_EFFECT.WALL_DAMAGE_HALF_WIDTH * 2.0, FIRE_EFFECT.WALL_HEIGHT)), damage_boundary, false, 2.0)


func _wall_overlaps(at: Vector2) -> bool:
	var size := Vector2(FIRE_EFFECT.WALL_DAMAGE_HALF_WIDTH * 2.0, FIRE_EFFECT.WALL_HEIGHT)
	var proposed := Rect2(at + Vector2(-size.x * 0.5, -size.y), size)
	for wall in walls:
		if is_instance_valid(wall) and not wall.is_queued_for_deletion():
			var existing := Rect2(wall.global_position + Vector2(-size.x * 0.5, -size.y), size)
			if proposed.intersects(existing):
				return true
	return false

func _place_wall(at: Vector2) -> bool:
	if wall_window > 0.0 and wall_remaining <= 0:
		return false
	if wall_window <= 0.0 and (wall_cast_active or skill_cooldowns[3] > 0.0):
		return false
	if _wall_overlaps(at):
		return false
	var displacements: Dictionary = {}
	for enemy in get_tree().get_nodes_in_group("rogue_test_enemies"):
		var wall_rect := Rect2(at + Vector2(-FIRE_EFFECT.WALL_WIDTH * 0.5, -FIRE_EFFECT.WALL_HEIGHT), Vector2(FIRE_EFFECT.WALL_WIDTH, FIRE_EFFECT.WALL_HEIGHT))
		var bounds := _enemy_bounds(enemy)
		if not enemy.alive or not wall_rect.intersects(bounds):
			continue
		if not preload("res://scripts/class_hit_knockback.gd").can_displace(enemy):
			return false
		var side := signf(enemy.global_position.x - at.x)
		if side == 0.0:
			side = 1.0
		var clearance := FIRE_EFFECT.WALL_WIDTH * 0.5 + bounds.size.x * 0.5 + 1.0
		var spot := Vector2(at.x + side * clearance, enemy.global_position.y)
		if not _wall_enemy_clear(spot):
			spot.x = at.x - side * clearance
			if not _wall_enemy_clear(spot):
				return false
		displacements[enemy] = spot
	for enemy in displacements:
		enemy.global_position = displacements[enemy]
	if wall_window <= 0.0:
		wall_window = 6.0
		wall_remaining = 4
		wall_cast_active = true
	wall_remaining -= 1
	var effect = FIRE_EFFECT.new()
	add_child(effect)
	effect.launch(self, "wall", at)
	skill_note = "Wall placed: %d remaining" % wall_remaining
	return true

func _wall_enemy_clear(spot: Vector2) -> bool:
	var shape := RectangleShape2D.new()
	shape.size = Vector2(44, 78)
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = shape
	query.transform = Transform2D(0.0, spot + Vector2(0, -40))
	query.collision_mask = 1 | 8
	query.collide_with_areas = true
	return get_world_2d().direct_space_state.intersect_shape(query, 1).is_empty()

func _enemy_bounds(enemy: Node2D) -> Rect2:
	if enemy.has_method("get_damage_bounds"):
		return enemy.get_damage_bounds()
	var collider := enemy.get_node_or_null("CollisionShape2D") as CollisionShape2D
	if collider != null and collider.shape is RectangleShape2D:
		var size: Vector2 = collider.shape.size * collider.global_scale.abs()
		return Rect2(collider.global_position - size * 0.5, size)
	return Rect2(enemy.global_position + Vector2(-22, -80), Vector2(44, 80))

func _fireball_impact(at: Vector2, normal: Vector2 = Vector2.ZERO) -> void:
	_class_cue("fireball", at)
	var effect := _play_effect_at("fireball_impact", at)
	effect.set_meta("terrain_light_offset", normal * 8.0)
	effect.speed_scale = 0.7
	effect.scale = Vector2.ONE * (FIREBALL_RADIUS * 2.0 / FIREBALL_IMPACT_PEAK_WIDTH)
	for enemy in get_tree().get_nodes_in_group("rogue_test_enemies"):
		if preload("res://scripts/combat_hurtbox.gd").distance_to(enemy, at, _enemy_bounds(enemy)) <= FIREBALL_RADIUS and (not enemy.has_method("_clear_line") or enemy._clear_line(at)):
			if _fire_skill_hit(enemy, BASE_STATS.FIREBALL_DAMAGE):
				preload("res://scripts/class_hit_knockback.gd").skill_push_from(enemy, at, facing, 6.0)

func _advance_meteors(delta: float) -> void:
	for job in meteor_jobs.duplicate():
		job.delay -= delta
		if job.delay <= 0.0:
			var hit := AREA_PROJECTILE_TERRAIN.landing_surface(get_world_2d().direct_space_state, job.target)
			if not hit.is_empty():
				var at: Vector2 = hit.position
				var effect = FIRE_EFFECT.new()
				add_child(effect)
				effect.impact_normal = hit.normal
				# Spawn above the current camera view with a shallower diagonal.
				var viewport := get_viewport()
				var screen_top: float = (viewport.get_canvas_transform().affine_inverse() * viewport.get_visible_rect().position).y
				var fall_height := maxf(450.0, at.y - screen_top + 256.0)
				var origin := at + Vector2(-1.6 * float(job.approach) * fall_height, -fall_height)
				effect.launch(self, "meteor", origin, at)
			meteor_jobs.erase(job)

func _meteor_impact(at: Vector2, approach: float = 1.0, normal: Vector2 = Vector2.UP) -> void:
	_class_cue("meteor", at)
	# The first impact frame's rock touches near (74, 96) in its 128px cell.
	# Draw behind terrain so later fragments do not appear beneath the surface.
	var impact := _play_effect_at("meteor_impact", at + Vector2(20 if approach < 0.0 else -20, -64))
	impact.flip_h = approach < 0.0
	impact.z_index = -1
	# Match the visible peak width to this meteor's damage diameter, while
	# keeping its first-frame contact at (32, 56) on the impact surface.
	var burst_scale := METEOR_RADIUS * 2.0 / METEOR_EXPLOSION_PEAK_WIDTH
	var explosion := _play_effect_at("meteor_explosion", at + Vector2(0, -(56.0 - 32.0) * burst_scale))
	explosion.set_meta("terrain_light_offset", at - explosion.global_position + normal * 8.0)
	explosion.scale = Vector2.ONE * burst_scale
	explosion.flip_h = approach < 0.0
	explosion.z_index = -1
	for enemy in get_tree().get_nodes_in_group("rogue_test_enemies"):
		if _combat_target_distance(enemy, at, Vector2.ZERO) <= METEOR_RADIUS:
			if _fire_skill_hit(enemy, 16.0):
				preload("res://scripts/class_hit_knockback.gd").skill_push_from(enemy, at, facing, 6.0)

func _fire_skill_hit(enemy: Node2D, damage: float) -> bool:
	if not is_instance_valid(enemy) or not enemy.alive:
		return false
	var id := enemy.get_instance_id()
	if scorching_flames_equipped:
		for caster in get_tree().get_nodes_in_group(BURN_SOURCES):
			var burn: Dictionary = caster.fire_status.get(id, {})
			if burn.get("burn_left", 0.0) > 0.0:
				damage *= 1.0 + BASE_STATS.SCORCHING_FLAMES_DAMAGE_BONUS
				break
	if not _combat_hit(enemy, damage):
		return false
	if not is_instance_valid(enemy) or not enemy.alive:
		return true
	var burn_state: Dictionary = fire_status.get(id, {"target": enemy, "burn_left": 0.0, "burn_tick": 1.0, "burn_emit_left": 0.0, "fx": null})
	if burn_state.burn_left <= 0.0:
		burn_state.burn_tick = 1.0
	burn_state.burn_left = BASE_STATS.SCORCHING_FLAMES_BURN_SECONDS if scorching_flames_equipped else BASE_STATS.FIRE_BURN_SECONDS
	if not is_instance_valid(burn_state.fx):
		var fx := Node2D.new()
		fx.name = "BurningParticles"
		fx.set_meta("terrain_light_offset", Vector2(0, -40))
		preload("res://scripts/terrain_skill_light.gd").attach(fx, "burn_status", _audio_class(), self)
		enemy.add_child(fx)
		burn_state.fx = fx
	fire_status[id] = burn_state
	return true

func _clear_burning() -> void:
	for burn_state in fire_status.values():
		if is_instance_valid(burn_state.fx):
			burn_state.fx.queue_free()
	fire_status.clear()

func _advance_fire_status(delta: float) -> void:
	for id in fire_status.keys():
		var burn_state: Dictionary = fire_status[id]
		if not is_instance_valid(burn_state.target) or not burn_state.target.alive:
			if is_instance_valid(burn_state.fx):
				burn_state.fx.queue_free()
			fire_status.erase(id)
			continue
		var enemy: Node2D = burn_state.target
		var burn_delta := minf(delta, float(burn_state.burn_left))
		burn_state.burn_left = maxf(0.0, burn_state.burn_left - delta)
		burn_state.burn_tick -= burn_delta
		while burn_state.burn_tick <= 0.0001 and enemy.alive:
			burn_state.burn_tick += 1.0
			if enemy.has_method("receive_ongoing_test_damage"):
				enemy.receive_ongoing_test_damage(BASE_STATS.FIRE_BURN_DAMAGE_PER_SECOND)
			else:
				enemy.receive_test_hit(BASE_STATS.FIRE_BURN_DAMAGE_PER_SECOND)
		if burn_state.burn_left > 0.0 and enemy.alive:
			burn_state.burn_emit_left -= delta
			if burn_state.burn_emit_left <= 0.0 and is_instance_valid(burn_state.fx):
				burn_state.burn_emit_left = 0.35
				_emit_burning_particle(burn_state.fx)
		else:
			if is_instance_valid(burn_state.fx):
				burn_state.fx.queue_free()
			fire_status.erase(id)

func _emit_burning_particle(parent: Node2D) -> void:
	var particle := _make_effect("burn_particle")
	parent.add_child(particle)
	particle.add_to_group("burning_particles")
	particle.position = Vector2(randf_range(-20.0, 20.0), randf_range(-60.0, -25.0))
	particle.animation_finished.connect(particle.queue_free)
	particle.play("burn_particle")
	var tween := particle.create_tween().set_parallel(true)
	tween.tween_property(particle, "position:y", particle.position.y - randf_range(12.0, 24.0), 0.8)
	tween.tween_property(particle, "modulate:a", 0.0, 0.25).set_delay(0.55)

func get_qa_status() -> String:
	return "FIRE MAGE AUDIO QA | WASD move • J attack • Shift dash • Z/X/C/V skills • Q cancel • E revive ally\nO projectile • H damage • R reset • T down • Y revive • U ghost • I patrol\n%s | HP %.0f | walls %d" % [skill_note, test_health, wall_remaining]
