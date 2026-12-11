extends Node

signal cue_played(cue: String)

const BASE_VOLUME_DB := -6.0
const FOOTSTEP_GAIN := 0.70

var cues: Dictionary = {}
var loop_player: AudioStreamPlayer
var manifest_path := "res://docs/warrior-phase3-sound-manifest.json"
var spatial_enabled := true
var audible_distance := 1800.0

func _ready() -> void:
	var data = JSON.parse_string(FileAccess.get_file_as_string(manifest_path))
	if not data is Dictionary or not data.has("cues"):
		push_error("Warrior audio manifest is missing")
		return
	cues = data.cues
	if AudioServer.get_bus_index("SFX") < 0:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, "SFX")
	loop_player = AudioStreamPlayer.new()
	loop_player.bus = "SFX"
	loop_player.volume_db = BASE_VOLUME_DB
	add_child(loop_player)

func play_cue(cue: String, world_position: Variant = null) -> AudioStreamPlayer:
	if not cues.has(cue) or get_child_count() >= 13:
		return null
	var stream := load(cues[cue].path) as AudioStream
	if not stream:
		push_error("Unable to load Warrior cue: " + cue)
		return null
	var player := AudioStreamPlayer.new()
	player.bus = "SFX"
	player.volume_db = _cue_volume(cue)
	player.stream = stream
	player.set_meta("cue", cue)
	if spatial_enabled:
		if world_position is Node2D:
			player.set_meta("world_position", world_position.global_position)
			player.set_meta("follow_target", weakref(world_position))
		elif world_position is Vector2:
			player.set_meta("world_position", world_position)
		else:
			player.set_meta("world_position", _owner_position())
		player.set_meta("fade_gain", 1.0)
	add_child(player)
	if spatial_enabled:
		_update_spatial_volume(player)
	player.finished.connect(player.queue_free)
	player.play()
	cue_played.emit(cue)
	return player

func _process(_delta: float) -> void:
	if not spatial_enabled:
		return
	for player in get_children():
		if player == loop_player and player.playing:
			player.set_meta("world_position", _owner_position())
			player.set_meta("fade_gain", 1.0)
		elif player is AudioStreamPlayer and player.has_meta("follow_target"):
			var target = player.get_meta("follow_target").get_ref()
			if is_instance_valid(target):
				player.set_meta("world_position", target.global_position)
		if player is AudioStreamPlayer and player.has_meta("world_position") and not player.is_queued_for_deletion():
			_update_spatial_volume(player)

func _update_spatial_volume(player: AudioStreamPlayer) -> void:
	var camera := get_viewport().get_camera_2d()
	if not is_instance_valid(camera):
		return
	var distance := camera.get_screen_center_position().distance_to(player.get_meta("world_position"))
	var gain := clampf(1.0 - distance / audible_distance, 0.0, 1.0) * float(player.get_meta("fade_gain", 1.0))
	player.volume_db = -80.0 if gain <= 0.0001 else _cue_volume(player.get_meta("cue", "")) + linear_to_db(gain)

func _cue_volume(cue: String) -> float:
	return BASE_VOLUME_DB + linear_to_db(FOOTSTEP_GAIN) if cue == "footstep" else BASE_VOLUME_DB

func _owner_position() -> Vector2:
	var owner_node := get_parent()
	var body = owner_node.get("body")
	if body is Node2D and is_instance_valid(body):
		return body.global_position
	return owner_node.global_position if owner_node is Node2D else Vector2.ZERO

func fade_player(player: AudioStreamPlayer, duration: float) -> void:
	if not is_instance_valid(player) or player.has_meta("fading"):
		return
	player.set_meta("fading", true)
	var tween := player.create_tween()
	if player.has_meta("world_position"):
		tween.tween_method(func(gain: float): player.set_meta("fade_gain", gain), float(player.get_meta("fade_gain")), 0.0, duration)
	else:
		tween.tween_property(player, "volume_db", -80.0, duration)
	tween.tween_callback(player.queue_free)

func stop_cue(cue: String) -> void:
	for player in get_children():
		if player is AudioStreamPlayer and player.get_meta("cue", "") == cue:
			player.stop()
			player.queue_free()

func fade_cue(cue: String, duration: float) -> void:
	for player in get_children():
		if player is AudioStreamPlayer and player.get_meta("cue", "") == cue and not player.has_meta("fading"):
			fade_player(player, duration)

func start_whirlwind() -> void:
	start_loop("whirlwind_loop")

func start_loop(cue: String) -> void:
	if not loop_player or loop_player.playing or not cues.has(cue):
		return
	var original := load(cues[cue].path) as AudioStreamWAV
	if not original:
		push_error("Unable to load sound loop: " + cue)
		return
	var loop := original.duplicate() as AudioStreamWAV
	loop.loop_mode = AudioStreamWAV.LOOP_FORWARD
	loop.loop_begin = 0
	loop.loop_end = int(loop.get_length() * loop.mix_rate)
	loop_player.stream = loop
	loop_player.play()
	cue_played.emit(cue)

func stop_whirlwind() -> void:
	if loop_player:
		loop_player.stop()

func _exit_tree() -> void:
	for child in get_children():
		if child is AudioStreamPlayer:
			child.stop()
			child.stream = null
