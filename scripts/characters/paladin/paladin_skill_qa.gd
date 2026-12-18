extends "res://scripts/characters/rogue/rogue_skill_qa.gd"

const CAST_RANGE := 500.0
const SPRITE_CELL_CENTER := Vector2(32, 32)
const MACE_CLIP_TIME := 0.8
const RECOVERY_SPEED := 1.5
const RECOVERY_TIME := MACE_CLIP_TIME / RECOVERY_SPEED
const GUARD_TIME := 0.2
const BANNER_TIME := 12.0
const BANNER_HALF_SIZE := Vector2(288.0, 185.0)
const BANNER_CENTER_OFFSET := Vector2(0, -16)
const OATH_TIME := 8.0
const OATH_COOLDOWN := 12.0
const OATH_RADIUS := 120.0
const OATH_BODY_OFFSET := Vector2(0, -40)
const OATH_FALL_HEIGHT := 460.0
const OATH_FALL_SECONDS := 0.35
const VANGUARD_COOLDOWN_SECONDS := 6.0
var guard_active := false
var guard_facing := 1
var guard_repeat_press := false
var guard_dragged := false
var self_oath_remaining := 0.0
var self_oath_fx: AnimatedSprite2D
var oath_cast_recipient: WeakRef
var oath_cast_left := 0.0
var oath_cast_active: bool:
	get: return lan_oath_cast_active if lan_replica else oath_cast_recipient != null
	set(value): lan_oath_cast_active = value
var lan_oath_cast_active := false
var banner_remaining := 0.0
var inside_banner: bool:
	get:
		if lan_replica:
			return lan_inside_banner
		return banner_remaining > 0.0 and is_instance_valid(banner_fx) and _banner_area().has_point(body.global_position)
	set(value):
		lan_inside_banner = value
var lan_inside_banner := false
var banner_heal_timer := 2.0
var banner_particle_timers: Array[float] = [0.1, 0.2, 0.3]
var banner_fx: AnimatedSprite2D
var banner_fade_fx: AnimatedSprite2D
var mace_fx: AnimatedSprite2D
var living_allies: Array[Node2D] = []
var locked_recipient: Node2D
var target_was_selected := false
var cast_delivered := false
var vanguard_cooldown := 0.0
var queued_paladin := -1
var queued_paladin_tap := false
var queued_paladin_order := -1

func _ready() -> void:
	super._ready()
	var data: Dictionary = CLASS_CATALOG.skill_manifest(&"paladin")
	skill_assets = data.assets
	skill_icons = data.icons
	select_character(3)
	body.position = Vector2(410, 560)
	for i in range(NAMES.size()):
		if sprites[i] != null:
			sprites[i].visible = i == 3
	for action in ["guard_raise", "guard_hold", "guard_forward", "guard_backward", "guard_lower", "mace_raise", "mace_hold", "mace_recover"]:
		_add_skill_animation(current.sprite_frames, action)
	current.frame_changed.connect(_position_mace_formation)
	for pos in ([Vector2(620, 560), Vector2(1080, 560)] if stage_character_index < 0 else []):
		var ally = preload("res://scripts/paladin_test_living_ally.gd").new()
		ally.position = pos
		add_child(ally)
		living_allies.append(ally)
	skill_note = "Paladin QA: temporary values"

func _input(event: InputEvent) -> void:
	if stage_character_index >= 0:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_B:
			take_directional_damage(20.0, -facing)
			return
		if event.physical_keycode == KEY_R:
			cancel_skill()
			if banner_remaining > 0.0:
				banner_remaining = 0.0
				_end_banner()
			self_oath_remaining = 0.0
			oath_cast_recipient = null
			oath_cast_left = 0.0
			vanguard_cooldown = 0.0
			if is_instance_valid(self_oath_fx):
				self_oath_fx.queue_free()
			for ally in living_allies:
				ally.reset_fixture()
				ally.oath_left = 0.0
			skill_cooldowns = [0.0, 0.0, 0.0, 0.0]
	super._input(event)

func oath_remaining(include_party := true) -> float:
	return maxf(self_oath_remaining, super.oath_remaining(include_party))

func _eligible(slot: int) -> bool:
	if (slot == 2 and oath_cast_active) or (slot == 3 and banner_remaining > 0.0):
		return false
	return super._eligible(slot)

func target_range_for_skill(_slot: int) -> float:
	return CAST_RANGE

func _physics_process(delta: float) -> void:
	vanguard_cooldown = maxf(0.0, vanguard_cooldown - delta)
	if self_oath_remaining > 0.0:
		self_oath_remaining = maxf(0.0, self_oath_remaining - delta)
		if self_oath_remaining == 0.0 and is_instance_valid(self_oath_fx):
			self_oath_fx.queue_free()
	_advance_oath_cast(delta)
	if banner_remaining > 0.0:
		banner_remaining = maxf(0.0, banner_remaining - delta)
		banner_heal_timer -= delta
		if banner_heal_timer <= 0.0:
			banner_heal_timer += 2.0
			_heal_banner_allies()
		if banner_remaining > 0.0:
			for i in range(banner_particle_timers.size()):
				banner_particle_timers[i] -= delta
				if banner_particle_timers[i] <= 0.0:
					banner_particle_timers[i] += 0.4
					_spawn_banner_particle(randi_range(1, 4))
		if banner_remaining == 0.0:
			_end_banner()
	if is_instance_valid(banner_fx):
		_update_banner_placement()
	if is_instance_valid(banner_fade_fx):
		banner_fade_fx.flip_h = facing < 0
		banner_fade_fx.position = Vector2(-facing * 14, -94)
	super._physics_process(delta)
	if active_slot in [1, 2] and transition in ["rogue_mace_raise", "rogue_mace_hold"]:
		var point := _paladin_input_point(active_slot)
		if target_selector_moved[active_slot]:
			var horizontal := point.x - body.global_position.x
			if absf(horizontal) > 12.0:
				facing = 1 if horizontal > 0.0 else -1
				current.flip_h = facing < 0
				_position_mace_formation()

func _heal_banner_allies() -> void:
	var area := _banner_area()
	var players := get_tree().get_nodes_in_group("wolf_target_actors")
	if self not in players:
		players.append(self)
	for player in players:
		if player.mode == "alive" and player.test_health > 0.0 and is_instance_valid(player.body) and area.has_point(player.body.global_position):
			player.test_health = minf(player.max_health, player.test_health + 4.0)
	for ally in living_allies:
		if is_instance_valid(ally) and ally.alive and area.has_point(ally.global_position):
			ally.health = minf(100.0, ally.health + 4.0)

func _release_daggers(_aim: Vector2) -> void:
	_class_cue("mace_swing")
	var motion := _play_effect_at("basic_motion", body.global_position + Vector2(guard_facing * 42, -52))
	motion.scale *= 1.3
	for enemy in get_tree().get_nodes_in_group("rogue_test_enemies"):
		if preload("res://scripts/class_hit_knockback.gd").overlaps(body, enemy, facing, 20, 100, -90, 0) and _combat_hit(enemy, BASE_STATS.PALADIN_MACE_DAMAGE):
			preload("res://scripts/class_hit_knockback.gd").push(enemy, facing, 8)
			_class_cue("mace_hit", enemy.global_position)
			var impact := _play_effect_at("basic_impact", enemy.global_position + Vector2(0, -48))
			impact.scale *= 1.3
			if vanguard_cooldown <= 0.0:
				if enemy.has_method("apply_stun"): enemy.apply_stun(2.0)
				vanguard_cooldown = VANGUARD_COOLDOWN_SECONDS

func _start_attack(direction: float, grounded: bool) -> void:
	var next_aim := super._attack_aim()
	if absf(next_aim.x) > 0.1:
		attack_facing = 1 if next_aim.x > 0.0 else -1
		facing = attack_facing
	super._start_attack(direction, grounded)
	guard_facing = facing

func _attack_aim() -> Vector2:
	if transition == "attack":
		return Vector2(attack_facing, 0)
	return super._attack_aim()

func _animation_finished(sprite: AnimatedSprite2D) -> void:
	if sprite == current and transition == "attack" and queued_paladin >= 0:
		transition = ""
		current.play("idle")
		return
	super._animation_finished(sprite)

func _handle_skill_input(delta: float) -> void:
	if _control_just_pressed(SKILL_ACTIONS[0]) and active_slot != 0 and not transition.is_empty() and transition != "dash" and _eligible(0):
		cancel_skill()
		_finish_action_cooldown()
		suppressed_slots[0] = false
		_begin_paladin(0)
		return
	for slot in range(4):
		var action: String = SKILL_ACTIONS[slot]
		var held := _control_pressed(action)
		var pressed := _control_just_pressed(action)
		var released := _control_just_released(action)
		if not held and not released:
			suppressed_slots[slot] = false
		if pressed:
			if slot == 0 and active_slot == 0 and transition in ["rogue_guard_raise", "rogue_guard_hold"]:
				guard_repeat_press = true
				guard_dragged = false
			press_serial += 1
			press_order[slot] = press_serial
			target_selector_moved[slot] = false
			keyboard_cursor_active[slot] = false
			aiming_slots[slot] = true
			if not suppressed_slots[slot] and _eligible(slot):
				if transition == "" and active_slot < 0:
					_begin_paladin(slot)
				elif not (slot == 0 and active_slot == 0) and _paladin_remaining() <= 0.2 and press_order[slot] > queued_paladin_order:
					queued_paladin = slot
					queued_paladin_tap = false
					queued_paladin_order = press_order[slot]
		elif held and not (slot == 0 and active_slot == 0) and not suppressed_slots[slot] and _eligible(slot) and transition != "" and _paladin_remaining() <= 0.2 and press_order[slot] > queued_paladin_order:
			queued_paladin = slot
			queued_paladin_tap = false
			queued_paladin_order = press_order[slot]
		if held and slot in [1, 2] and active_slot == slot:
			var axis := Vector2(_control_axis("qa_aim_left", "qa_aim_right"), _control_axis("qa_aim_up", "qa_aim_down"))
			if skill_aim[slot].length() > 12.0:
				target_selector_moved[slot] = true
			elif axis.length() > 0.2:
				var origin := body.global_position + Vector2(0, -40)
				if not keyboard_cursor_active[slot]:
					keyboard_cursor[slot] = origin
					keyboard_cursor_active[slot] = true
				keyboard_cursor[slot] = origin + (keyboard_cursor[slot] + axis.normalized() * 450.0 * delta - origin).limit_length(CAST_RANGE)
				target_selector_moved[slot] = true
		if held and slot == 0 and active_slot == 0 and transition == "rogue_guard_hold":
			var direction := _input_direction(0)
			if skill_aim[0].length() > 12.0 or absf(_control_axis("qa_aim_left", "qa_aim_right")) > 0.2:
				guard_dragged = true
				guard_facing = 1 if direction.x > 0.0 else -1
				facing = guard_facing
				current.flip_h = facing < 0
		if released:
			aiming_slots[slot] = false
			if queued_paladin == slot:
				if slot == 3:
					queued_paladin_tap = true
				else:
					queued_paladin = -1
					queued_paladin_order = -1
			if active_slot == slot:
				if slot == 0:
					if guard_repeat_press and not guard_dragged and transition in ["rogue_guard_raise", "rogue_guard_hold"]:
						_lower_guard()
					guard_repeat_press = false
					guard_dragged = false
				elif slot in [1, 2]:
					_release_cast(slot)
			skill_aim[slot] = Vector2.ZERO
			skill_world[slot] = Vector2.ZERO
	if transition == "" and active_slot < 0 and queued_paladin >= 0:
		var slot := queued_paladin
		var valid := _eligible(slot) and (queued_paladin_tap if slot == 3 else _control_pressed(SKILL_ACTIONS[slot]))
		queued_paladin = -1
		queued_paladin_order = -1
		if valid:
			_begin_paladin(slot)

func _paladin_remaining() -> float:
	if transition in ["rogue_guard_lower", "rogue_mace_recover"]:
		return maxf(0.0, (GUARD_TIME if transition == "rogue_guard_lower" else RECOVERY_TIME) - skill_time)
	return _remaining_current()

func _begin_paladin(slot: int) -> void:
	if slot == 3:
		_start_banner()
		return
	active_slot = slot
	skill_time = 0.0
	body.velocity.x = 0.0
	if slot == 0:
		guard_repeat_press = false
		guard_dragged = false
		_class_cue("guard")
		guard_active = false
		guard_facing = facing
		transition = "rogue_guard_raise"
		current.play("guard_raise", 4.0)
		skill_progress_started.emit(skill_icons["Guard"].path, SKILL_ACTIONS[slot])
	else:
		transition = "rogue_mace_raise"
		cast_delivered = false
		locked_recipient = null
		target_was_selected = false
		current.play("mace_raise", MACE_CLIP_TIME / _raise_duration(slot))
		skill_progress_started.emit(skill_icons["Purge Heal" if slot == 1 else "Divine Oath"].path, SKILL_ACTIONS[slot])

func _raise_duration(slot: int) -> float:
	if slot == 0:
		return GUARD_TIME
	return BASE_STATS.PURGE_HEAL_CAST_SECONDS if slot == 1 else BASE_STATS.DIVINE_OATH_CAST_SECONDS

func _lower_guard() -> void:
	if transition == "rogue_guard_raise":
		skill_progress_finished.emit(minf(skill_time / GUARD_TIME, 0.99), false)
	guard_active = false
	transition = "rogue_guard_lower"
	skill_time = 0.0
	body.velocity.x = 0.0
	current.play("guard_lower", 4.0)

func _release_cast(slot: int) -> void:
	if transition == "rogue_mace_raise":
		skill_progress_finished.emit(minf(skill_time / _raise_duration(slot), 0.99), false)
		_cancel_active()
		return
	if transition != "rogue_mace_hold":
		return
	skill_progress_finished.emit(1.0, true)
	target_was_selected = target_selector_moved[slot]
	var point := _paladin_input_point(slot)
	locked_recipient = _paladin_target(point, slot) if target_was_selected else (body if slot == 2 else null)
	if not is_instance_valid(locked_recipient):
		skill_note = "No valid target"
		_cancel_active()
		return
	if slot == 2:
		_class_cue("oath_cast")
	_stop_mace_fx()
	transition = "rogue_mace_recover"
	skill_time = 0.0
	cast_delivered = false
	current.play("mace_recover", RECOVERY_SPEED)

func _step_skill(delta: float) -> void:
	if transition == "rogue_revive":
		body.velocity.x = 0.0
		if not body.is_on_floor():
			body.velocity.y += GRAVITY * delta
		body.move_and_slide()
		return
	if not body.is_on_floor() and (transition not in ["rogue_mace_recover", "rogue_guard_lower"] or (transition == "rogue_mace_recover" and not cast_delivered)):
		_cancel_active()
		return
	skill_time += delta * animation_rate
	body.velocity.x = 0.0
	if not body.is_on_floor():
		body.velocity.y += GRAVITY * delta
	if transition in ["rogue_guard_raise", "rogue_mace_raise"]:
		var duration := _raise_duration(active_slot)
		skill_progress_changed.emit(minf(skill_time / duration, 1.0))
		if skill_time >= duration:
			skill_progress_finished.emit(1.0, true)
			if active_slot == 0:
				transition = "rogue_guard_hold"
				guard_active = true
				current.play("guard_hold", 1.0)
			else:
				transition = "rogue_mace_hold"
				current.play("mace_hold")
				_start_mace_formation("purge_glow" if active_slot == 1 else "oath_pulse")
			skill_time = 0.0
	elif transition == "rogue_guard_hold":
		var direction := _control_axis("qa_left", "qa_right")
		body.velocity.x = direction * MOVE_SPEED * 0.5 * movement_speed_multiplier()
		facing = guard_facing
		current.flip_h = facing < 0
		_ensure_animation("guard_hold" if absf(direction) < 0.1 else ("guard_forward" if direction * facing > 0 else "guard_backward"))
	elif transition == "rogue_mace_recover":
		if not cast_delivered and skill_time >= 0.25 / RECOVERY_SPEED:
			cast_delivered = true
			_deliver_cast()
		if skill_time >= RECOVERY_TIME:
			_cancel_active()
	elif transition == "rogue_guard_lower" and skill_time >= GUARD_TIME:
		_cancel_active()
	body.move_and_slide()

func _paladin_input_point(slot: int) -> Vector2:
	if skill_aim[slot].length() > 12.0:
		return skill_world[slot]
	if keyboard_cursor_active[slot]:
		return keyboard_cursor[slot]
	return body.global_position + Vector2(0, -40)

func _paladin_target(point: Vector2, slot: int) -> Node2D:
	var candidates: Array = get_tree().get_nodes_in_group("rogue_test_enemies") if slot == 1 else stage_support_recipients(living_allies) + [body]
	var best: Node2D
	var distance := 85.0
	for target in candidates:
		if not is_instance_valid(target) or (target != body and not target.alive) or body.global_position.distance_to(target.global_position) > CAST_RANGE:
			continue
		var d := _combat_target_distance(target, point)
		if d < distance:
			best = target
			distance = d
	return best

func _deliver_cast() -> void:
	if not is_instance_valid(locked_recipient):
		return
	if locked_recipient != body and (not locked_recipient.alive or body.global_position.distance_to(locked_recipient.global_position) > CAST_RANGE):
		return
	if active_slot == 1:
		_queue_action_cooldown(1, BASE_STATS.PURGE_HEAL_COOLDOWN_SECONDS)
		if _combat_hit(locked_recipient, BASE_STATS.PURGE_HEAL_DAMAGE):
			_class_cue("purge", locked_recipient.global_position)
			if locked_recipient.has_method("apply_stun"): locked_recipient.apply_stun(BASE_STATS.PURGE_HEAL_STUN_SECONDS)
			_play_effect_at("purge_strike", locked_recipient.global_position + Vector2(0, -40))
			test_health = minf(max_health, test_health + 5.0)
			_play_effect_at("purge_heal", body.global_position + Vector2(0, -52))
	else:
		_drop_hammer(locked_recipient, true)

func _advance_oath_cast(delta: float) -> void:
	if oath_cast_left <= 0.0:
		return
	var recipient := oath_cast_recipient.get_ref() as Node2D
	var remaining := 0.0
	if is_instance_valid(recipient):
		remaining = self_oath_remaining if recipient == body else float(recipient.oath_left)
	oath_cast_left = maxf(0.0, oath_cast_left - delta)
	if remaining <= 0.0 or oath_cast_left == 0.0:
		_end_oath_cast()

func _end_oath_cast() -> void:
	oath_cast_recipient = null
	oath_cast_left = 0.0
	skill_cooldowns[2] = OATH_COOLDOWN

func _drop_hammer(target: Node2D, track_cooldown := false) -> void:
	var recipient_ref: WeakRef = weakref(target)
	if track_cooldown:
		oath_cast_recipient = recipient_ref
	var hammer := _make_effect("oath_hammer")
	add_child(hammer)
	hammer.z_as_relative = false
	hammer.z_index = 2
	_position_oath_hammer(hammer, target, 0.0)
	hammer.play("oath_hammer")
	var tween := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_method(func(progress: float):
		if track_cooldown and oath_cast_recipient != recipient_ref:
			hammer.hide()
			return
		var recipient := recipient_ref.get_ref() as Node2D
		if is_instance_valid(recipient):
			_position_oath_hammer(hammer, recipient, progress)
	, 0.0, 1.0, OATH_FALL_SECONDS)
	tween.tween_callback(func():
		hammer.queue_free()
		if track_cooldown and oath_cast_recipient != recipient_ref:
			return
		var recipient := recipient_ref.get_ref() as Node2D
		if is_instance_valid(recipient) and (recipient == body or recipient.alive):
			_deliver_oath_impact(recipient)
			if track_cooldown:
				oath_cast_left = OATH_TIME
		elif track_cooldown:
			_end_oath_cast()
	)

func _oath_origin(recipient: Node2D) -> Vector2:
	return recipient.global_position + OATH_BODY_OFFSET

func _oath_ground_contact(recipient: Node2D) -> Vector2:
	var feet := recipient.global_position
	# Start at the recipient's feet so overhead ledges cannot intercept the drop.
	var ray := PhysicsRayQueryParameters2D.create(feet + Vector2.UP * 4.0, feet + Vector2.DOWN * TERRAIN_TILE_SIZE * 8.0, body.collision_mask)
	var hit := get_world_2d().direct_space_state.intersect_ray(ray)
	return hit.get("position", Vector2.INF)

func _position_oath_hammer(hammer: AnimatedSprite2D, recipient: Node2D, progress: float) -> void:
	var contact := _oath_ground_contact(recipient)
	hammer.visible = contact.is_finite()
	if hammer.visible:
		# The visible underside of the hammer sits 22 native pixels below center.
		hammer.global_position = contact + Vector2.UP * (22.0 * hammer.global_scale.y + OATH_FALL_HEIGHT * (1.0 - progress))

func _deliver_oath_impact(recipient: Node2D) -> void:
	var origin := _oath_origin(recipient)
	var contact := _oath_ground_contact(recipient)
	if contact.is_finite():
		_class_cue("oath_impact", contact)
		var impact := _play_effect_at("oath_impact", contact)
		impact.scale = Vector2.ONE * (OATH_RADIUS * 2.0 / 62.0)
		# Keep the drawn lower edge on the surface and place the light at the explosion origin.
		impact.global_position = contact + Vector2.UP * 25.0 * impact.global_scale.y
		impact.set_meta("terrain_light_offset", origin - impact.global_position)
	for enemy in get_tree().get_nodes_in_group("rogue_test_enemies"):
		if enemy.alive and _combat_target_distance(enemy, origin, Vector2.ZERO) <= OATH_RADIUS and _combat_hit(enemy, 14.0):
			if enemy.has_method("apply_stun"): enemy.apply_stun(1.0)
	if recipient == body:
		self_oath_remaining = OATH_TIME
		if is_instance_valid(self_oath_fx):
			self_oath_fx.queue_free()
		self_oath_fx = _make_effect("oath_glint")
		body.add_child(self_oath_fx)
		self_oath_fx.position = Vector2(0, -52)
		self_oath_fx.play("oath_glint")
	else:
		recipient.oath_left = OATH_TIME
		if is_instance_valid(recipient.oath_fx):
			recipient.oath_fx.queue_free()
		recipient.oath_fx = _make_effect("oath_glint")
		recipient.add_child(recipient.oath_fx)
		recipient.oath_fx.position = Vector2(0, -52)
		recipient.oath_fx.play("oath_glint")

func _start_banner() -> void:
	if banner_remaining > 0.0:
		return
	_class_cue("banner_entrance")
	_class_cue("banner_theme", body)
	banner_remaining = BANNER_TIME
	banner_heal_timer = 2.0
	banner_particle_timers = [0.1, 0.2, 0.3]
	add_to_group("active_battle_banners")
	banner_fx = _make_effect("banner_appear")
	_add_skill_animation(banner_fx.sprite_frames, "banner_loop")
	body.add_child(banner_fx)
	banner_fx.position = Vector2(-facing * 18, -94)
	banner_fx.z_index = -2
	var attached := banner_fx
	attached.animation_finished.connect(func():
		if is_instance_valid(attached) and attached == banner_fx and banner_remaining > 0.0:
			attached.play("banner_loop")
	)
	banner_fx.play("banner_appear")

func _banner_area() -> Rect2:
	return Rect2(body.global_position + BANNER_CENTER_OFFSET - BANNER_HALF_SIZE, BANNER_HALF_SIZE * 2.0)

func _spawn_banner_particle(variant: int) -> void:
	var particle := _make_effect("banner_particle_%d" % variant)
	add_child(particle)
	particle.global_position = body.global_position + BANNER_CENTER_OFFSET + Vector2(randf_range(-BANNER_HALF_SIZE.x, BANNER_HALF_SIZE.x), randf_range(-BANNER_HALF_SIZE.y, BANNER_HALF_SIZE.y))
	particle.z_index = 0
	particle.animation_finished.connect(particle.queue_free)
	particle.play("banner_particle_%d" % variant)

func _update_banner_placement() -> void:
	if not is_instance_valid(banner_fx):
		return
	banner_fx.flip_h = facing < 0
	banner_fx.position = Vector2(-facing * (10 if banner_fx.animation == "banner_loop" else 7), -94 if banner_fx.animation == "banner_loop" else -92)

func _end_banner() -> void:
	remove_from_group("active_battle_banners")
	skill_cooldowns[3] = 16.0
	if is_instance_valid(class_audio):
		class_audio.stop_cue("banner_theme")
	if is_instance_valid(banner_fx):
		banner_fx.queue_free()
	var fade := _make_effect("banner_fade")
	banner_fade_fx = fade
	body.add_child(fade)
	fade.position = Vector2(-facing * 14, -94)
	fade.z_index = -2
	fade.flip_h = facing < 0
	fade.animation_finished.connect(fade.queue_free)
	fade.play("banner_fade")

func _start_mace_formation(action: String) -> void:
	mace_fx = _make_effect(action)
	mace_fx.scale = Vector2.ONE * float(skill_assets[action].mace_formation.scale)
	body.add_child(mace_fx)
	mace_fx.play(action)
	_position_mace_formation()

func _position_mace_formation() -> void:
	if not is_instance_valid(mace_fx) or current.animation != &"mace_hold":
		return
	var head: Array = skill_assets.mace_hold.mace_head_pixels[current.frame]
	var pivot: Array = skill_assets[String(mace_fx.animation)].mace_formation.pivot_pixels
	var local_head := Vector2(head[0], head[1]) - SPRITE_CELL_CENTER
	var local_pivot := Vector2(pivot[0], pivot[1]) - SPRITE_CELL_CENTER
	mace_fx.flip_h = current.flip_h
	if current.flip_h:
		local_head.x = -local_head.x
		local_pivot.x = -local_pivot.x
	mace_fx.offset = -local_pivot
	mace_fx.global_position = current.to_global(local_head + current.offset)

func _stop_mace_fx() -> void:
	if is_instance_valid(mace_fx):
		mace_fx.queue_free()
	mace_fx = null

func _cancel_active() -> void:
	_stop_mace_fx()
	guard_active = false
	active_slot = -1
	transition = ""
	body.velocity.x = 0.0
	current.play("idle")

func cancel_skill() -> void:
	if active_slot == 0 and transition in ["rogue_guard_raise", "rogue_guard_hold"] and not _dash_requested():
		_lower_guard()
		return
	queued_paladin = -1
	queued_paladin_order = -1
	if active_slot in [0, 1, 2] and current != null:
		if transition in ["rogue_guard_raise", "rogue_mace_raise", "rogue_mace_hold"]:
			skill_progress_finished.emit(minf(skill_time / _raise_duration(active_slot), 1.0), false)
		_stop_mace_fx()
		guard_active = false
	super.cancel_skill()

func cancel_skill_gesture(slot: int) -> void:
	if queued_paladin == slot and active_slot != slot:
		queued_paladin = -1
		queued_paladin_order = -1
		suppressed_slots[slot] = true
		aiming_slots[slot] = false
	else:
		cancel_skill()

func take_directional_damage(amount: float, source_direction: int) -> void:
	_apply_incoming_damage(amount, source_direction)

func _personal_damage_multiplier(source_direction: int) -> float:
	return 0.3 if guard_active and source_direction == guard_facing else 1.0

func _update_camera_and_pointer(delta: float) -> void:
	if not _uses_local_aim():
		return
	var desired := Vector2(clampf(body.global_position.x, _camera_min_x(), _camera_max_x()), _camera_base_y())
	if active_slot in [1, 2] and transition in ["rogue_mace_raise", "rogue_mace_hold"]:
		_style_skill_guides(active_slot, [range_preview, target_cursor, area_preview])
		range_preview.show_area(body.global_position + Vector2(0, -40), CAST_RANGE)
		var point := _paladin_input_point(active_slot)
		var aimed_target := _paladin_target(point, active_slot) if target_selector_moved[active_slot] else (body if active_slot == 2 else null)
		target_cursor.show_at(point, target_selector_moved[active_slot] and not is_instance_valid(aimed_target))
		_update_target_highlight(aimed_target, active_slot)
		if active_slot == 2 and is_instance_valid(aimed_target):
			area_preview.show_area(_oath_origin(aimed_target), OATH_RADIUS)
		else:
			area_preview.visible = false
		var lead := point - body.global_position - Vector2(0, -40)
		desired.x = clampf(desired.x + lead.x * 0.7, _camera_min_x(), _camera_max_x())
		desired.y = clampf(desired.y + lead.y * 0.7, (848.0 if stage_character_index >= 0 else 0.0), (1448.0 if stage_character_index >= 0 else 600.0))
	else:
		target_cursor.visible = false
		_update_target_highlight(null)
		area_preview.visible = false
		range_preview.visible = false
	$Camera2D.global_position = $Camera2D.global_position.lerp(desired + (get_meta("stage_camera_pan", Vector2.ZERO) if stage_character_index >= 0 else Vector2.ZERO), 1.0 - exp(-6.0 * delta))
	powder_guide.visible = false
	aim_pointer.visible = false
	queue_redraw()

func get_qa_status() -> String:
	return "PALADIN QA | WASD move • J attack • Shift dash • Z Guard • X Purge • C Oath • V Banner\nQ cancel • E ally revive • H/B front/rear damage • R reset • T down • Y revive • U ghost\nI dummy movement%s\n%s | HP %.0f | Guard %s | Banner %.1f | Oath %.1f" % [_qa_clip_hint(), skill_note, test_health, "ON" if guard_active else "OFF", banner_remaining, self_oath_remaining]
