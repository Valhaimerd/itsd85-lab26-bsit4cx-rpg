extends CanvasLayer

const UI_SETTINGS = preload("res://scripts/ui/ui_settings.gd")
const CLASS_CATALOG = preload("res://scripts/character_catalog.gd")
const BASE_STATS = preload("res://scripts/character_base_stats.gd")
const CANVAS := Vector2(1280, 720)
const ACTION_SIZE := Vector2(78, 78)
const BASE_SKILL_SIZE := ACTION_SIZE * 1.3 * 0.9
const SKILL_SIZE := BASE_SKILL_SIZE * 1.05
const MOVE_SIZE := 221.0 * 0.85
const MOVE_CENTER := Vector2(215.5, 505.5)
const MOVE_INPUT_RADIUS := 75.4
const MOVE_MIN_MARGIN := Vector2(40, 32)
const LEFT_CAMERA_PAN_AREA := Rect2(116, 94, 364, 330)
const ATTACK_REFERENCE_SIZE := 195.0 * 1.1
const ATTACK_SIZE := ATTACK_REFERENCE_SIZE * 0.85
const ATTACK_BOTTOM_OFFSET := -24.0
const ATTACK_MIN_BOTTOM_MARGIN := 55.0
const RIGHT_MARGIN_OFFSET := 117.0
const RIGHT_MIN_MARGIN := 47.0
const LOWER_ROW_OVERHANG := 11.0
const SLOT_GAP := 10.0
const CHARGE_BAR_Y := 519.0
const CANCEL_FRAME := Rect2(864, 168, 82, 82)
const CANCEL_FOOTPRINT := Rect2(834, 140, 144, 110)
const SLOT_ACTIONS := ["qa_skill_weapon", "qa_skill_1", "qa_skill_2", "qa_skill_3"]
const HUD_PATH := "res://assets/ui/hud/"
const ICON_PATH := "res://assets/ui/phase2/"
const ACTIVE_SKILL_TINT := Color(0.65, 0.65, 0.65)
const COOLDOWN_TINT := Color(0.48, 0.48, 0.48)
const SKILL_CANCEL_OVERLAY := Color(0.96, 0.18, 0.20, 0.55)
const LAN_LATENCY := preload("res://scripts/multiplayer/lan_latency.gd")
const LATENCY_INSET := 8.0

var canvas: Control
var control_size := UI_SETTINGS.DEFAULT_CONTROL_SIZE
var layout_safe := Rect2()
var hud: Control
var right_controls: Control
var vignette: ColorRect
var status: Label
var latency_label: Label
var bases: Dictionary = {}
var thumbs: Dictionary = {}
var slots: Array[Dictionary] = []
var buttons: Dictionary = {}
var owners: Dictionary = {}
var claimed: Dictionary = {}
var skill_positions: Dictionary = {}
var left_camera_pan_area := Rect2()
var pan_origin := Vector2.ZERO
var camera_pan_scale := 1.0
var aim_origin := Vector2.ZERO
var dash_origin := Vector2.ZERO
var dash_guide: Node2D
var cancel_control: Control
var revive_group: Control
var revive_ring: Line2D
var charge_bar: ColorRect
var charge_track: ColorRect
var charge_fill: ColorRect
var charge_icon: TextureRect
var progress_hold_action := ""
var progress_waiting_for_release := false
var qa: Node
var party_status: Control
var party_portraits := {}
const PLAYER_STATUS := preload("res://scripts/player_status_icons.gd")
var active_status_effects: Array = []

func _ready() -> void:
	qa = get_parent()
	dash_guide = preload("res://scripts/ui/directional_aim_pointer.gd").new()
	qa.add_child.call_deferred(dash_guide)
	dash_guide.length = qa.DASH_SPEED * qa.DASH_MOVE_SECONDS
	canvas = Control.new()
	canvas.size = CANVAS
	canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(canvas)
	vignette = ColorRect.new()
	vignette.size = CANVAS
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shader := Shader.new()
	shader.code = "shader_type canvas_item; void fragment() { vec2 p = abs(UV * 2.0 - 1.0); float edge = pow(pow(p.x, 4.0) + pow(p.y, 4.0), 0.25); COLOR = vec4(0.0, 0.0, 0.0, smoothstep(0.55, 1.12, edge) * 0.38); }"
	var material := ShaderMaterial.new()
	material.shader = shader
	vignette.material = material
	canvas.add_child(vignette)
	hud = Control.new()
	hud.size = CANVAS
	set_hud_opacity(preload("res://scripts/ui/ui_settings.gd").DEFAULT_HUD_OPACITY)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.add_child(hud)
	if qa.get_parent().has_method("switch_class") or _player_camera_pan_available() or qa.get_script().resource_path == "res://scripts/characters/warrior/warrior_skill_qa.gd":
		party_status = preload("res://scripts/ui/party_status_display.gd").new()
		party_status.row_width_factor = 1.2
		hud.add_child(party_status)
	charge_bar = preload("res://scripts/ui/skill_progress_bar.gd").new()
	hud.add_child(charge_bar)
	charge_track = charge_bar.track
	charge_fill = charge_bar.fill
	charge_icon = charge_bar.skill_icon
	qa.skill_progress_started.connect(_start_skill_progress)
	qa.skill_progress_changed.connect(charge_bar.update_progress)
	qa.skill_progress_finished.connect(_finish_skill_progress)
	right_controls = Control.new()
	right_controls.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(right_controls)
	_joystick("move", MOVE_CENTER - Vector2.ONE * MOVE_SIZE / 2.0, MOVE_SIZE)
	_joystick("attack", Vector2.ZERO, ATTACK_SIZE)
	var button_step := SKILL_SIZE + Vector2.ONE * SLOT_GAP
	var upper_left := Vector2((ATTACK_SIZE - SKILL_SIZE.x - button_step.x) / 2.0, -button_step.y)
	var weapon_pos := Vector2(minf(0.0, upper_left.x) - button_step.x, ATTACK_SIZE - SKILL_SIZE.y + LOWER_ROW_OVERHANG)
	var slot_positions := [
		weapon_pos,
		weapon_pos - Vector2(0, button_step.y),
		upper_left,
		upper_left + Vector2(button_step.x, 0),
	]
	revive_group = Control.new()
	revive_group.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right_controls.add_child(revive_group)
	_button("revive", revive_group, Vector2(ATTACK_SIZE + SLOT_GAP, weapon_pos.y), ICON_PATH + "Dash and Revival Icons/Revival.png", "REVIVE", SKILL_SIZE)
	revive_ring = Line2D.new()
	revive_ring.width = 3.5
	revive_ring.default_color = Color("f4ca76")
	revive_group.add_child(revive_ring)
	_button("dash", right_controls, weapon_pos - Vector2(button_step.x, 0), ICON_PATH + "Dash and Revival Icons/Dash.png", "DASH", SKILL_SIZE)
	var paths := ["Whirlwind.png", "Throw Weapon.png", "Wild Charge.png", "Berserker.png"]
	for i in range(4):
		_button("skill" + str(i), right_controls, slot_positions[i], ICON_PATH + "Warrior/" + paths[i], "", SKILL_SIZE, true)
		slots.append(buttons["skill" + str(i)])
	cancel_control = Control.new()
	cancel_control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(cancel_control)
	_picture(cancel_control, _art("Action Control Frame Source.png", Rect2(158, 165, 938, 922)), CANCEL_FRAME.position, CANCEL_FRAME.size)
	_picture(cancel_control, _art("Cancel Skill X Source.png", Rect2(444, 202, 647, 625)), Vector2(881, 185), Vector2(48, 48))
	_label(cancel_control, "Cancel Skill", Vector2(834, 140), Vector2(144, 23), 18)
	status = _label(canvas, "", Vector2(28, 18), Vector2(1224, 74), 16)
	if is_instance_valid(party_status):
		status.position = Vector2(245, 12)
		status.size = Vector2(790, 100)
		status.add_theme_font_size_override("font_size", 13)
	if qa.get_script().resource_path in ["res://scripts/characters/warrior/warrior_skill_qa.gd", "res://scripts/characters/rogue/rogue_skill_qa.gd", "res://scripts/characters/archer/archer_skill_qa.gd", "res://scripts/characters/paladin/paladin_skill_qa.gd", "res://scripts/characters/priest/priest_skill_qa.gd", "res://scripts/characters/fire_mage/fire_mage_skill_qa.gd", "res://scripts/characters/frost_mage/frost_mage_skill_qa.gd", "res://scripts/characters/arcane_mage/arcane_mage_skill_qa.gd"]:
		status.size.y = 88
	if qa.get_parent().has_method("switch_class") or _player_camera_pan_available() or qa.get_script().resource_path == "res://scripts/characters/warrior/warrior_skill_qa.gd":
		status.position = Vector2(280, 552)
		status.size = Vector2(390, 160)
		status.add_theme_font_size_override("font_size", 11)
		status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.visible = qa.stage_character_index < 0
	if is_instance_valid(qa.lan_match):
		latency_label = _label(canvas, "", Vector2.ZERO, Vector2(100, 22), 17)
		latency_label.name = "LanLatency"
		latency_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		latency_label.mouse_filter = Control.MOUSE_FILTER_PASS
		_update_latency()
	var viewport := get_viewport()
	viewport.size_changed.connect(_layout)
	tree_exiting.connect(viewport.size_changed.disconnect.bind(_layout), CONNECT_ONE_SHOT)
	_layout()

func set_hud_opacity(opacity: float) -> void:
	hud.modulate.a = opacity

func _art(file: String, region: Rect2) -> Texture2D:
	var atlas := AtlasTexture.new()
	atlas.atlas = load(HUD_PATH + file) as Texture2D
	atlas.region = region
	return atlas

func _picture(parent: Node, texture: Texture2D, pos: Vector2, dimensions: Vector2) -> TextureRect:
	var node := TextureRect.new()
	node.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	node.stretch_mode = TextureRect.STRETCH_SCALE
	node.texture = texture
	node.position = pos
	node.size = dimensions
	node.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(node)
	return node

func _label(parent: Node, value: String, pos: Vector2, dimensions: Vector2, font_size: int) -> Label:
	var node := Label.new()
	node.text = value
	node.position = pos
	node.size = dimensions
	node.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	node.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	node.add_theme_font_size_override("font_size", font_size)
	node.add_theme_color_override("font_color", Color("f7dfb5"))
	node.add_theme_color_override("font_outline_color", Color("181319"))
	node.add_theme_constant_override("outline_size", 3)
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(node)
	return node

func _joystick(key: String, pos: Vector2, dimension := 170.0) -> void:
	var thumb_size := 44.0 * dimension / 170.0
	var parent := right_controls if key == "attack" else hud
	bases[key] = _picture(parent, _art("Joystick Base Source.png", Rect2(171, 170, 912, 908)), pos, Vector2.ONE * dimension)
	thumbs[key] = _picture(parent, _art("Joystick Thumb Source.png", Rect2(471, 480, 321, 321)), pos + Vector2.ONE * (dimension - thumb_size) / 2.0, Vector2.ONE * thumb_size)
	if key == "attack":
		_label(parent, "ATK", pos + Vector2((dimension - 60) / 2.0, dimension - 48), Vector2(60, 23), 15)

func _button(key: String, parent: Control, pos: Vector2, path: String, caption: String, dimensions := ACTION_SIZE, skill := false) -> void:
	var margin := 9.0 * dimensions.x / ACTION_SIZE.x
	var frame := _picture(parent, _art("Action Control Frame Source.png", Rect2(158, 165, 938, 922)), pos, dimensions)
	var icon := _picture(parent, load(path) as Texture2D, pos + Vector2.ONE * margin, dimensions - Vector2.ONE * margin * 2.0)
	var cancel_overlay: ColorRect
	if skill:
		cancel_overlay = ColorRect.new()
		cancel_overlay.color = SKILL_CANCEL_OVERLAY
		cancel_overlay.position = icon.position
		cancel_overlay.size = icon.size
		cancel_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cancel_overlay.hide()
		parent.add_child(cancel_overlay)
	var highlight := Panel.new()
	highlight.position = pos
	highlight.size = dimensions
	highlight.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var outline := StyleBoxFlat.new()
	outline.bg_color = Color(0, 0, 0, 0)
	outline.border_color = Color("ffe294")
	outline.set_border_width_all(3)
	highlight.add_theme_stylebox_override("panel", outline)
	highlight.visible = false
	parent.add_child(highlight)
	var timer := _label(parent, "", pos + Vector2(3, (dimensions.y - 48) / 2.0), Vector2(dimensions.x - 6, 48), 22)
	if not caption.is_empty():
		_label(parent, caption, pos + Vector2(0, -23), Vector2(dimensions.x, 20), 15)
	buttons[key] = {"frame": frame, "icon": icon, "timer": timer, "highlight": highlight}
	if skill:
		buttons[key].cancel_overlay = cancel_overlay

func _start_skill_progress(icon_path: String, hold_action: String) -> void:
	progress_hold_action = hold_action
	progress_waiting_for_release = false
	charge_bar.begin_progress(load(icon_path) as Texture2D)

func _finish_skill_progress(progress: float, completed: bool) -> void:
	if completed and not progress_hold_action.is_empty() and Input.is_action_pressed(progress_hold_action):
		charge_bar.update_progress(1.0)
		progress_waiting_for_release = true
	else:
		progress_waiting_for_release = false
		charge_bar.finish_progress(progress, completed)

func _layout() -> void:
	var view := get_viewport().get_visible_rect()
	_apply_layout(view, viewport_safe_rect(view))

static func viewport_safe_rect(view: Rect2) -> Rect2:
	if OS.has_feature("mobile"):
		var area := DisplayServer.get_display_safe_area()
		var window_size := Vector2(DisplayServer.window_get_size())
		if area.has_area() and window_size.x > 0.0 and window_size.y > 0.0:
			var safe_area_offset := Vector2(area.position - DisplayServer.window_get_position())
			var ratio := view.size / window_size
			var bounded := view.intersection(Rect2(view.position + safe_area_offset * ratio, Vector2(area.size) * ratio))
			if bounded.has_area():
				return bounded
	return view

func set_control_size(multiplier: float) -> void:
	control_size = clampf(multiplier, UI_SETTINGS.MIN_CONTROL_SIZE, UI_SETTINGS.MAX_CONTROL_SIZE)
	if is_instance_valid(canvas):
		_layout()

static func information_scale(safe: Rect2) -> float:
	return minf(1.0, minf(safe.size.x / 1024.0, safe.size.y / CANVAS.y))

func _apply_layout(view: Rect2, safe: Rect2) -> void:
	# Revive defines the right edge even while hidden.
	var cluster_start := Vector2(buttons.dash.frame.position.x, slots[2].frame.position.y)
	var cluster_end: Vector2 = buttons.revive.frame.get_rect().end
	var cluster := Rect2(cluster_start, cluster_end - cluster_start)
	var auto_scale := minf(1.0, minf(view.size.x / CANVAS.x, safe.size.y / CANVAS.y))
	var fit_width := safe.size.x / (MOVE_SIZE + cluster.size.x + SLOT_GAP + MOVE_MIN_MARGIN.x + RIGHT_MIN_MARGIN)
	var fit_height := safe.size.y / (maxf(MOVE_SIZE, cluster.size.y) + ATTACK_MIN_BOTTOM_MARGIN)
	var factor := minf(auto_scale * control_size, minf(fit_width, fit_height))
	if factor <= 0.0:
		return
	var origin := view.get_center() - CANVAS * factor * 0.5
	if layout_safe != safe or not canvas.position.is_equal_approx(origin) or not is_equal_approx(canvas.scale.x, factor):
		if not owners.is_empty():
			cancel_pointer_inputs()
		elif is_instance_valid(party_status):
			party_status.end_status_hold(party_status.held_pointer)
	layout_safe = safe
	camera_pan_scale = factor / auto_scale
	canvas.scale = Vector2.ONE * factor
	canvas.position = origin
	var safe_hud := Rect2((safe.position - origin) / factor, safe.size / factor)
	var extra := maxf(0.0, (view.size.x / auto_scale - CANVAS.x) * 0.5)
	var reference_left := view.get_center().x - CANVAS.x * auto_scale * 0.5
	var preferred_left := reference_left + (MOVE_CENTER.x - extra * 0.4 - MOVE_SIZE * 0.5) * auto_scale
	var side_room := maxf(0.0, safe_hud.size.x - MOVE_SIZE - cluster.size.x - SLOT_GAP)
	var min_right_gap := minf(RIGHT_MIN_MARGIN * auto_scale / factor, side_room)
	var right_margin_offset := RIGHT_MARGIN_OFFSET * auto_scale / factor
	var max_side_gap := minf(side_room - min_right_gap, (side_room + right_margin_offset) / 2.0)
	var side_gap := clampf((preferred_left - safe.position.x) / factor, minf(MOVE_MIN_MARGIN.x * auto_scale / factor, max_side_gap), max_side_gap)
	var max_bottom_gap := maxf(0.0, safe_hud.size.y - MOVE_SIZE)
	var preferred_bottom := (CANVAS.y - MOVE_CENTER.y - MOVE_SIZE * 0.5) * auto_scale / factor
	var bottom_gap := clampf(preferred_bottom, minf(MOVE_MIN_MARGIN.y, max_bottom_gap), max_bottom_gap)
	bases.move.position = Vector2(safe_hud.position.x + side_gap, safe_hud.end.y - bottom_gap - MOVE_SIZE)
	var pan_area := LEFT_CAMERA_PAN_AREA
	pan_area.size.y = maxf(0.0, minf(pan_area.end.y, bases.move.position.y) - pan_area.position.y)
	left_camera_pan_area = pan_area.intersection(safe_hud)
	var right_gap := maxf(min_right_gap, side_gap - right_margin_offset)
	var max_combat_bottom_gap := maxf(0.0, safe_hud.size.y - cluster.size.y)
	var min_combat_bottom_gap := minf(ATTACK_MIN_BOTTOM_MARGIN - LOWER_ROW_OVERHANG, max_combat_bottom_gap)
	var combat_bottom_gap := clampf(bottom_gap + ATTACK_BOTTOM_OFFSET - LOWER_ROW_OVERHANG, min_combat_bottom_gap, max_combat_bottom_gap)
	right_controls.position = safe_hud.end - cluster.end - Vector2(right_gap, combat_bottom_gap)
	cluster.position += right_controls.position
	var charge_bounds := Rect2(Vector2.ZERO, charge_bar.size).merge(charge_icon.get_parent().get_rect())
	charge_bounds.position *= charge_bar.scale
	charge_bounds.size *= charge_bar.scale
	var max_charge_y := safe_hud.end.y - charge_bounds.end.y
	var charge_y := clampf(CHARGE_BAR_Y, safe_hud.position.y - charge_bounds.position.y, max_charge_y)
	charge_bounds.position += Vector2(charge_bar.position.x, charge_y)
	if charge_bounds.intersects(cluster):
		charge_y = minf(max_charge_y, charge_y + cluster.end.y + SLOT_GAP - charge_bounds.position.y)
	charge_bar.position.y = charge_y
	var cancel_origin := CANCEL_FOOTPRINT.position.clamp(safe_hud.position, safe_hud.end - CANCEL_FOOTPRINT.size)
	if Rect2(cancel_origin, CANCEL_FOOTPRINT.size).intersects(cluster):
		var above := cluster.position.y - CANCEL_FOOTPRINT.size.y - SLOT_GAP
		if above >= safe_hud.position.y:
			cancel_origin.y = above
		else:
			cancel_origin.x = maxf(safe_hud.position.x, cluster.position.x - CANCEL_FOOTPRINT.size.x - SLOT_GAP)
	cancel_control.position = cancel_origin - CANCEL_FOOTPRINT.position
	thumbs.move.position = bases.move.position + (bases.move.size - thumbs.move.size) / 2.0
	vignette.position = (view.position - canvas.position) / factor
	vignette.size = view.size / factor
	var info_scale := information_scale(safe) / factor
	if is_instance_valid(party_status):
		party_status.scale = Vector2.ONE * info_scale
		party_status.position = safe_hud.position + Vector2(4.0 * info_scale, 0.0)
		party_status.set_safe_bounds(Rect2((safe_hud.position - party_status.position) / info_scale, safe_hud.size / info_scale))
	if is_instance_valid(latency_label):
		latency_label.scale = Vector2.ONE * info_scale
		latency_label.position = Vector2(safe_hud.position.x + LATENCY_INSET * info_scale, safe_hud.end.y - (latency_label.size.y + LATENCY_INSET) * info_scale)

func _update_latency() -> void:
	var session: Node = qa.lan_match.session
	var milliseconds: int = session.latency_msec()
	var value := LAN_LATENCY.text(milliseconds)
	if latency_label.text == value:
		return
	latency_label.text = value
	latency_label.add_theme_color_override("font_color", LAN_LATENCY.color(milliseconds))
	var context := "Highest round-trip latency among guests" if session.is_host() else "Round-trip latency to the host"
	latency_label.accessibility_name = "%s: %s" % [context, value if milliseconds > 0 else "unavailable"]
	latency_label.tooltip_text = latency_label.accessibility_name

func _cancel_hit_rect() -> Rect2:
	return Rect2(CANCEL_FRAME.position + cancel_control.position, CANCEL_FRAME.size)

func _points_at_cancel(point: Vector2) -> bool:
	return cancel_control.is_visible_in_tree() and _cancel_hit_rect().has_point(point)

func _refresh_cancel_hover() -> void:
	var mask := 0
	if not is_instance_valid(qa.lan_match) or not qa.lan_match.gameplay_input_blocked():
		for id in skill_positions:
			if _points_at_cancel(skill_positions[id]):
				mask |= 1 << int(String(owners[id]).trim_prefix("skill"))
	qa.skill_cancel_hover_mask = mask
	for i in range(slots.size()):
		slots[i].cancel_overlay.visible = (mask & (1 << i)) != 0

func _skill_in_use(slot: int) -> bool:
	var action: String = qa.transition
	if qa.recovery_cooldown_slot == slot or (action.begins_with("rogue_") and qa.active_slot == slot):
		return true
	# Some skills remain active after the caster's animation ends.
	match [qa.selected, slot]:
		[0, 0]:
			return action == "skill_whirlwind"
		[0, 1]:
			return qa.throw_aiming or action == "skill_throw"
		[0, 2]:
			return action == "skill_wild" or qa.wild_left > 0.0
		[0, 3]:
			return action == "skill_berserk" or qa.berserk_left > 0.0
		[2, 1]:
			return qa.prepared_arrows > 0 and qa.power_remaining > 0.0
		[3, 2]:
			return qa.oath_cast_active
		[3, 3]:
			return qa.banner_remaining > 0.0
		[4, 3]:
			return qa.barrier_left > 0.0
		[5, 3]:
			return qa.wall_cast_active
		[6, 3]:
			return qa.blizzard_active
		[7, 3]:
			return qa.blink_aiming
	return false

func _process(_delta: float) -> void:
	refresh_presentation()

func _party_portrait(index: int) -> Texture2D:
	if not party_portraits.has(index):
		party_portraits[index] = CLASS_CATALOG.default_portrait(index, {"classes": qa.catalog})
	return party_portraits[index]

func refresh_presentation() -> void:
	if is_instance_valid(dash_guide) and dash_guide.visible and is_instance_valid(qa.body):
		dash_guide.global_position = qa.body.global_position + Vector2(0, -54)
		var direction: float = qa.dash_pointer_direction if qa.dash_pointer_direction != 0.0 else qa.facing
		dash_guide.rotation = 0.0 if direction > 0 else PI
	if not qa.is_node_ready():
		return
	if is_instance_valid(latency_label):
		_update_latency()
	if is_instance_valid(party_status):
		var player_state: String = "alive" if qa.mode in ["alive", "reviving"] else ("dead" if qa.mode == "ghost" else "downed")
		var selected_class: int = clampi(qa.selected, 0, CLASS_CATALOG.IDS.size() - 1)
		var player_data := {"name": CLASS_CATALOG.NAMES[selected_class] + " (you)", "health": qa.test_health, "max_health": qa.max_health, "state": player_state, "portrait": _party_portrait(selected_class)}
		if is_instance_valid(qa.lan_match):
			var member: Dictionary = qa.lan_match.players.get(qa.lan_match.local_id, {})
			if not member.is_empty():
				player_data["name"] = member.name
				player_data["seat"] = int(member.seat) + 1
			player_data["shield"] = qa.lan_match.party_shield(qa.lan_match.local_id)
		elif selected_class == 4:
			player_data["shield"] = qa._state(qa.body).shield
		party_status.set_party(0, player_data)
		var test_ally = qa.get_node_or_null("TestAlly")
		if is_instance_valid(qa.lan_match):
			var teammates: Array = qa.lan_match.party_rows()
			for i in range(3):
				var teammate: Dictionary = teammates[i] if i < teammates.size() else {}
				if not teammate.is_empty():
					teammate["portrait"] = _party_portrait(teammate["class"])
				party_status.set_party(i + 1, teammate)
		elif qa.qa_use_skill_arena_shortcuts:
			for index in range(2):
				var ally = test_ally if index == 0 else qa.get_node_or_null("TestAlly2")
				if is_instance_valid(ally):
					party_status.set_party(index + 1, {
						"name": ally.display_name, "health": ally.health, "max_health": ally.max_health,
						"state": "alive" if ally.alive else "downed",
						"shield": ally.shield_hp if selected_class == 4 else 0.0,
					})
		else:
			party_status.set_party(1, {"name": "Rogue (test ally)", "state": "downed" if test_ally.downed else "alive", "portrait": _party_portrait(1)} if test_ally else {})
		var received: Dictionary = qa.lan_match.local_status_effects(qa) if is_instance_valid(qa.lan_match) else PLAYER_STATUS.collect(qa, [qa])
		active_status_effects = PLAYER_STATUS.describe(received)
		if selected_class == 0 and qa.wild_left > 0.0:
			active_status_effects.append({"id": "wild_charge", "name": "Wild Charge", "description": "Increases movement speed and grants +%d Armor." % BASE_STATS.WILD_CHARGE_ARMOR_BONUS, "icon": ICON_PATH + "Warrior/Wild Charge.png", "seconds": qa.wild_left})
		if selected_class == 0 and qa.berserk_left > 0.0:
			active_status_effects.append({"id": "berserker", "name": "Berserker", "description": "Increases attack speed and melee damage. Adds 1 HP to eligible hit heals.", "icon": ICON_PATH + "Warrior/Berserker.png", "seconds": qa.berserk_left})
		if selected_class == 0 and qa.passive_stacks > 0:
			active_status_effects.append({"id": "killing_spree", "name": "Killing Spree", "description": "Eligible hits build damage stks and heal 1 HP per attack, up to once every 0.1 s.", "icon": ICON_PATH + "Warrior/Killing Spree.png", "seconds": qa.passive_stack_left, "stacks": qa.passive_stacks})
		if selected_class == 2 and qa.rhythm_stacks > 0:
			active_status_effects.append({"id": "rhythm", "name": "Rhythm", "description": "Speeds up bow draw, charge, Barrage and Rain of Arrows.", "icon": ICON_PATH + "Archer/Rhythm.png", "seconds": qa.rhythm_left, "stacks": qa.rhythm_stacks})
		if selected_class == 2 and qa.prepared_arrows > 0 and qa.power_remaining > 0.0:
			active_status_effects.append({"id": "power_shot", "name": "Power Shot", "description": "Prepared power arrows remaining.", "icon": ICON_PATH + "Archer/Power Shot.png", "seconds": qa.power_remaining, "stacks": qa.prepared_arrows})
		if selected_class == 3 and qa.guard_active:
			active_status_effects.append({"id": "guard", "name": "Guard", "description": "Guard is active.", "icon": ICON_PATH + "Paladin/Guard.png"})
		if qa.mode != "alive":
			active_status_effects.clear()
		var encounter := qa.get_node_or_null("EncounterQA") as CanvasLayer
		party_status.encounter_panel = encounter.panel if is_instance_valid(encounter) and encounter.visible else null
		party_status.set_effects(active_status_effects)
	if progress_waiting_for_release and (not Input.is_action_pressed(progress_hold_action) or qa.mode != "alive" or qa.previewing):
		progress_waiting_for_release = false
		charge_bar.finish_progress(1.0, true)
	status.text = qa.get_qa_status()
	if qa.qa_class_selection_managed:
		status.text += "\nP Character Selection"
	if qa.qa_use_skill_arena_shortcuts:
		status.text += " • - Damage allies • = Heal allies"
	revive_group.visible = qa.can_revive_ally()
	cancel_control.visible = qa.can_cancel_skill()
	_refresh_cancel_hover()
	var dash_remaining: float = qa.dash_cooldown_remaining()
	buttons.dash.timer.text = "%ds" % ceili(dash_remaining) if dash_remaining > 0.0 else ""
	buttons.dash.icon.modulate = COOLDOWN_TINT if dash_remaining > 0.0 else Color.WHITE
	for i in range(slots.size()):
		var remaining: float = qa.skill_cooldowns[i]
		var in_use := _skill_in_use(i)
		var cooling_down := remaining > 0.0
		var held: bool = not cooling_down and qa.mode == "alive" and not qa.previewing and Input.is_action_pressed(SLOT_ACTIONS[i])
		slots[i].highlight.visible = in_use or held
		slots[i].timer.text = "%ds" % ceili(remaining) if cooling_down and not in_use else ""
		var tint := Color.WHITE
		if in_use:
			tint = ACTIVE_SKILL_TINT
		elif cooling_down:
			tint = COOLDOWN_TINT
		elif held:
			tint = Color(1.25, 1.25, 1.25)
		slots[i].icon.modulate = tint
	revive_ring.clear_points()
	if qa.revive_progress > 0.0:
		var origin: Vector2 = buttons.revive.frame.position + SKILL_SIZE / 2.0
		for i in range(33):
			var angle: float = -PI / 2.0 + TAU * qa.revive_progress * float(i) / 32.0
			revive_ring.add_point(origin + Vector2(cos(angle), sin(angle)) * (SKILL_SIZE.x * 0.45))

func begin_pointer(id: int, point: Vector2) -> void:
	if owners.has(id):
		return
	if _points_at_cancel(point):
		_cancel_skill_input()
		return
	for key in ["move", "attack"]:
		var local_point := point - right_controls.position if key == "attack" else point
		if bases[key].get_rect().has_point(local_point):
			if claimed.has(key):
				return
			owners[id] = key
			claimed[key] = id
			move_pointer(id, point)
			if key == "attack":
				Input.action_press("qa_attack")
			return
	for key in ["revive", "dash", "skill0", "skill1", "skill2", "skill3"]:
		if key == "revive" and not revive_group.visible:
			continue
		if buttons[key].frame.get_rect().has_point(point - right_controls.position):
			if claimed.has(key):
				return
			owners[id] = key
			claimed[key] = id
			if key == "dash":
				dash_origin = point
				qa.dash_pointer_direction = 0.0
				dash_guide.visible = qa.dash_cooldown_remaining() <= 0.0
				return
			if key == "skill1":
				aim_origin = point
				qa.set_pointer_aim(Vector2.ZERO)
			if key.begins_with("skill"):
				skill_positions[id] = point
			Input.action_press(_action_for(key))
			return
	if (_player_camera_pan_available() or qa.get_parent().has_method("set_camera_pan")) and not claimed.has("camera_pan") and _camera_pan_hit(point):
		owners[id] = "camera_pan"
		claimed["camera_pan"] = id
		pan_origin = point
		_set_camera_pan(Vector2.ZERO, true)

func _camera_pan_hit(point: Vector2) -> bool:
	if point.x >= CANVAS.x * 0.5 and point.y < 560.0:
		return true
	if not left_camera_pan_area.has_point(point):
		return false
	if is_instance_valid(party_status):
		var viewport_point := canvas.get_global_transform() * point
		for entry: Dictionary in party_status.party_rows:
			var row: Control = entry.row
			if row.is_visible_in_tree() and row.get_global_rect().has_point(viewport_point):
				return false
	return true

func _player_camera_pan_available() -> bool:
	return qa.has_method("set_camera_pan") and (not "stage_character_index" in qa or qa.stage_character_index >= 0 or qa.has_method("_update_perception"))

func _set_camera_pan(pan_offset: Vector2, active: bool) -> void:
	if _player_camera_pan_available():
		qa.set_camera_pan(pan_offset, active)
	elif qa.get_parent().has_method("set_camera_pan"):
		qa.get_parent().set_camera_pan(pan_offset, active)

func move_pointer(id: int, point: Vector2) -> void:
	if not owners.has(id):
		return
	var key: String = owners[id]
	if key == "camera_pan":
		_set_camera_pan((point - pan_origin) * (2.0 * camera_pan_scale), true)
	elif key in ["move", "attack"]:
		var base: TextureRect = bases[key]
		var thumb: TextureRect = thumbs[key]
		var radius := 58.0 * base.size.x / 170.0
		var local_point := point - right_controls.position if key == "attack" else point
		var center := base.position + base.size / 2.0
		var input_radius := MOVE_INPUT_RADIUS if key == "move" else radius
		var drag := (local_point - center).limit_length(input_radius)
		var direction := drag / input_radius
		thumb.position = center + direction * radius - thumb.size / 2.0
		if key == "move":
			_set_axis_actions(direction)
		else:
			_update_attack_pointer(drag, radius)
	elif key.begins_with("skill"):
		skill_positions[id] = point
		if not _points_at_cancel(point):
			_update_skill_pointer(id, point, int(key.trim_prefix("skill")))
		_refresh_cancel_hover()
	elif key == "dash":
		var dx := point.x - dash_origin.x
		qa.dash_pointer_direction = signf(dx) if absf(dx) > 12.0 else 0.0

func _update_attack_pointer(drag: Vector2, radius: float) -> void:
	qa.set_attack_aim(drag / radius)

func _update_skill_pointer(_id: int, point: Vector2, slot: int) -> void:
	if slot == 1:
		qa.set_pointer_aim(point - aim_origin)

func end_pointer(id: int, point: Vector2) -> void:
	if not owners.has(id):
		return
	var key: String = owners[id]
	owners.erase(id)
	claimed.erase(key)
	if skill_positions.erase(id):
		_refresh_cancel_hover()
	if key == "camera_pan":
		_set_camera_pan(Vector2.ZERO, false)
		return
	if key == "dash":
		var dx := point.x - dash_origin.x
		qa.dash_pointer_direction = signf(dx) if absf(dx) > 12.0 else 0.0
		dash_guide.visible = false
		Input.action_press("qa_dash")
		await get_tree().physics_frame
		await get_tree().physics_frame
		Input.action_release("qa_dash")
		qa.dash_pointer_direction = 0.0
		return
	if key in ["move", "attack"]:
		thumbs[key].position = bases[key].position + (bases[key].size - thumbs[key].size) / 2.0
		if key == "move":
			_set_axis_actions(Vector2.ZERO)
		else:
			Input.action_release("qa_attack")
			qa.set_attack_aim(Vector2.ZERO)
	else:
		if key.begins_with("skill") and _points_at_cancel(point):
			_cancel_skill_input(int(key.trim_prefix("skill")))
		Input.action_release(_action_for(key))

func _cancel_skill_input(slot: int = -1) -> void:
	if is_instance_valid(qa.lan_match):
		qa.lan_match.queue_cancel(slot)
	elif slot < 0:
		qa.cancel_skill()
	else:
		qa.cancel_skill_gesture(slot)

func _action_for(key: String) -> String:
	if key == "revive":
		return "qa_ally_revive"
	if key == "dash":
		return "qa_dash"
	return SLOT_ACTIONS[int(key.trim_prefix("skill"))]

func _set_axis_actions(direction: Vector2) -> void:
	var vertical := absf(direction.y) >= 0.8
	for pair in [["qa_left", -direction.x], ["qa_right", direction.x], ["qa_jump", -direction.y if vertical else 0.0], ["qa_crouch", direction.y if vertical else 0.0]]:
		if pair[1] > 0.35:
			Input.action_press(pair[0], pair[1])
		else:
			Input.action_release(pair[0])

func _input(event: InputEvent) -> void:
	if is_instance_valid(qa.lan_match) and qa.lan_match.gameplay_input_blocked():
		return
	if event is InputEventScreenTouch and event.device != InputEvent.DEVICE_ID_EMULATION:
		if is_instance_valid(party_status):
			if event.pressed:
				party_status.begin_status_hold(event.index, event.position, active_status_effects)
			else:
				party_status.end_status_hold(event.index)
		var point: Vector2 = canvas.get_global_transform().affine_inverse() * event.position
		if event.canceled:
			if owners.get(event.index) in ["camera_pan", "move"]:
				end_pointer(event.index, point)
			elif owners.has(event.index):
				cancel_pointer_inputs()
		elif event.pressed:
			begin_pointer(event.index, point)
		else:
			end_pointer(event.index, point)
	elif event is InputEventScreenDrag and event.device != InputEvent.DEVICE_ID_EMULATION:
		move_pointer(event.index, canvas.get_global_transform().affine_inverse() * event.position)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.device != InputEvent.DEVICE_ID_EMULATION:
		if is_instance_valid(party_status):
			if event.pressed:
				party_status.begin_status_hold(-1, event.position, active_status_effects)
			else:
				party_status.end_status_hold(-1)
		var point: Vector2 = canvas.get_global_transform().affine_inverse() * event.position
		if event.pressed:
			begin_pointer(-1, point)
		else:
			end_pointer(-1, point)
	elif event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT and event.device != InputEvent.DEVICE_ID_EMULATION:
		move_pointer(-1, canvas.get_global_transform().affine_inverse() * event.position)

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		cancel_pointer_inputs()
	elif what == NOTIFICATION_PAUSED:
		for key in ["camera_pan", "move"]:
			if claimed.has(key):
				end_pointer(claimed[key], Vector2.ZERO)

func cancel_pointer_inputs() -> void:
	if is_instance_valid(party_status):
		party_status.end_status_hold(party_status.held_pointer)
	if claimed.has("dash"):
		owners.erase(claimed["dash"])
		claimed.erase("dash")
		dash_guide.visible = false
		qa.dash_pointer_direction = 0.0
	if is_instance_valid(qa):
		_cancel_skill_input()
	for id in owners.keys():
		end_pointer(id, Vector2.ZERO)
