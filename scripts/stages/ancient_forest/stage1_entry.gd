extends Node

signal navigation_requested(action: String)
signal stage_entered

const BIOMES = preload("res://scripts/biome_catalog.gd")
const PROGRESS = preload("res://scripts/solo_stage_progress.gd")
const LOAD_RESOURCES = preload("res://scripts/stages/ancient_forest/stage1_loading_resources.gd")
const LOADING_UI = preload("res://scripts/ui/loading_preview.gd")
const SELECTION_SCENE = preload("res://scenes/ui/character_selection/CharacterSelectionPreview.tscn")
const CLASS_CATALOG = preload("res://scripts/character_catalog.gd")
var selection: Control
var stage: Node2D
var encounter: Node2D
var result: Node
var loading_layer: CanvasLayer
var loading_view: Control
var biome: Dictionary = BIOMES.get_entry(BIOMES.DEFAULT_ID)
var stage_path: String = biome.world_scene
var progress_path := PROGRESS.PATH
var difficulty_tier := 0
var navigation_pending := false
var lan_enabled := false
var lan_session: Node
var lan_match: Node
var lan_attempt := -1
var lan_working := false
var lan_revealed := false
var lan_started := false

func configure_biome(entry: Dictionary) -> void:
	biome = entry
	stage_path = entry.world_scene

func _ready() -> void:
	set_process(lan_enabled)
	selection = SELECTION_SCENE.instantiate()
	selection.preview_outside_dismiss = false
	if lan_enabled:
		lan_session = get_node("/root/LanSession")
		selection.configure_lan(lan_session)
		selection.selection_cancelled.connect(_cancel_lan_flow)
		lan_session.room_changed.connect(_update_lan_roster)
	else:
		difficulty_tier = PROGRESS.allowed_ancient_forest_tier(difficulty_tier, progress_path)
		selection.loading_requested.connect(_on_loading_requested)
		selection.selection_cancelled.connect(func(): _navigate("Map"))
	add_child(selection)

func configure_lan() -> void:
	lan_enabled = true

func _process(_delta: float) -> void:
	if lan_working or get_node("/root/HUDTransition").active: return
	var snapshot: Dictionary = lan_session.snapshot
	var attempt: int = snapshot.get("attempt_id", -1)
	match snapshot.get("phase", ""):
		"loading":
			if attempt != lan_attempt:
				_prepare_lan_stage(snapshot)
		"revealing":
			if attempt == lan_attempt and not lan_revealed and lan_session.seconds_remaining() <= 0.0:
				_reveal_lan_stage(attempt)
		"playing":
			if attempt == lan_attempt and lan_revealed and not lan_started and lan_session.seconds_remaining() <= 0.0:
				lan_started = true
				stage.process_mode = Node.PROCESS_MODE_INHERIT
				stage.get_node("Terrain").process_mode = Node.PROCESS_MODE_INHERIT
				lan_match.begin_play()
		"result":
			if attempt == lan_attempt and not is_instance_valid(result):
				get_node("/root/HUDTransition").run(_present_result.bind(snapshot.cleared, snapshot.message))

func _prepare_lan_stage(snapshot: Dictionary) -> void:
	lan_working = true
	var attempt: int = snapshot.attempt_id
	lan_attempt = attempt
	var index := -1
	for member in snapshot.players:
		if member.peer_id == lan_session.local_peer_id():
			index = member.locked
			break
	if not CLASS_CATALOG.has_index(index):
		_fail_lan_loading(attempt, "The party's character assignment is missing.")
		return
	difficulty_tier = biome.scenarios.normalize_tier(snapshot.scenario)
	await get_node("/root/HUDTransition").run(_open_lan_loading.bind(index, attempt))
	if not _lan_current(attempt):
		lan_working = false
		return
	var tree := get_tree()
	var map_resources := await LOAD_RESOURCES.load_batch(tree, biome.loading_resources.map_paths(stage_path), _report_lan_progress.bind(attempt, 0.0, 0.3))
	if not _lan_current(attempt):
		lan_working = false
		return
	var scene := map_resources.get(stage_path) as PackedScene
	if scene == null:
		_fail_lan_loading(attempt, "%s could not be loaded." % biome.title)
		return
	loading_view.set_task("Preparing party assets…")
	var character_paths := PackedStringArray()
	for member in snapshot.players:
		var class_index: int = member.locked
		if not CLASS_CATALOG.has_index(class_index):
			_fail_lan_loading(attempt, "One of the party's characters could not be loaded.")
			return
		var paths := LOAD_RESOURCES.character_paths(class_index)
		if paths.is_empty():
			_fail_lan_loading(attempt, "One of the party's characters could not be loaded.")
			return
		character_paths.append_array(paths)
	var character_resources := await LOAD_RESOURCES.load_batch(tree, character_paths, _report_lan_progress.bind(attempt, 0.3, 0.6))
	if not _lan_current(attempt):
		lan_working = false
		return
	if character_resources.is_empty():
		_fail_lan_loading(attempt, "The party's character assets could not be loaded.")
		return
	loading_view.set_task("Preparing the arena…")
	var candidate := scene.instantiate()
	if not candidate is Node2D or not candidate.has_method("create_party_actor") or not candidate.has_node("Terrain"):
		if is_instance_valid(candidate): candidate.free()
		_fail_lan_loading(attempt, "%s could not be loaded." % biome.title)
		return
	stage = candidate
	stage.name = "LanArena"
	stage.difficulty_tier = difficulty_tier
	stage.scenario_rules = biome.scenarios
	stage.lan_managed = true
	stage.process_mode = Node.PROCESS_MODE_DISABLED
	stage.hide()
	add_child(stage)
	stage.get_node("Terrain").process_mode = Node.PROCESS_MODE_ALWAYS
	var runtime: Script = load("res://scripts/multiplayer/lan_match.gd")
	if runtime == null or not runtime.can_instantiate():
		_fail_lan_loading(attempt, "The LAN match could not be initialized.")
		return
	lan_match = runtime.new()
	lan_match.name = "LanMatch"
	lan_match.stage = stage
	lan_match.session = lan_session
	lan_match.config = snapshot
	lan_match.match_finished.connect(_publish_lan_result.bind(attempt))
	stage.add_child(lan_match)
	var prepared: bool = await lan_match.prepare()
	if not _lan_current(attempt):
		lan_working = false
		return
	if not prepared:
		_fail_lan_loading(attempt, "The party's arena could not be prepared.")
		return
	if not await _warm_stage_presentation(loading_view) or not _lan_current(attempt):
		lan_working = false
		return
	loading_view.set_task("Waiting for party…")
	loading_view.set_load_progress(1.0)
	lan_working = false
	lan_session.report_loaded(attempt)

func _lan_current(attempt: int) -> bool:
	return is_inside_tree() and lan_attempt == attempt and lan_session.snapshot.get("attempt_id") == attempt and lan_session.snapshot.get("phase") in ["loading", "revealing", "playing"]

func _report_lan_progress(fraction: float, attempt: int, start: float, span: float) -> void:
	if _lan_current(attempt) and is_instance_valid(loading_view):
		loading_view.set_load_progress(start + span * fraction)

func _open_lan_loading(index: int, attempt: int) -> void:
	if not _lan_current(attempt): return
	release_lan_inputs()
	for node in [result, stage]:
		if is_instance_valid(node):
			remove_child(node)
			node.queue_free()
	result = null
	stage = null
	lan_match = null
	lan_revealed = false
	lan_started = false
	_discard_loading_view()
	_show_loading_view(index)
	_update_lan_roster(lan_session.snapshot)

func _update_lan_roster(snapshot: Dictionary) -> void:
	if is_instance_valid(loading_view) and snapshot.get("attempt_id") == lan_attempt:
		loading_view.set_party(snapshot.get("players", []))

func _reveal_lan_stage(attempt: int) -> void:
	lan_working = true
	await get_node("/root/HUDTransition").run(func():
		if not _lan_current(attempt): return
		_discard_loading_view()
		if is_instance_valid(selection):
			selection.queue_free()
			selection = null
		stage.show()
		lan_match.reveal()
		stage_entered.emit())
	lan_working = false
	if _lan_current(attempt):
		lan_revealed = true
		lan_session.report_stage_revealed(attempt)

func _fail_lan_loading(attempt: int, reason: String) -> void:
	lan_working = false
	if _lan_current(attempt):
		lan_session.report_load_failed(attempt, reason)

func _cancel_lan_flow() -> void:
	var phase: String = lan_session.snapshot.get("phase", "")
	if lan_session.is_host():
		if phase == "selecting":
			lan_session.return_to_lobby()
	elif phase in ["selecting", "countdown"]:
		lan_session.leave_room()

func release_lan_inputs() -> void:
	if is_instance_valid(lan_match):
		lan_match._release_touch_inputs()

func _publish_lan_result(outcome: Dictionary, attempt: int) -> void:
	if _lan_current(attempt) and lan_session.is_host():
		lan_session.publish_result(outcome.get("cleared", false), outcome.get("message", ""))

func _on_loading_requested(assignments: Dictionary) -> void:
	var transition = get_node("/root/HUDTransition")
	if navigation_pending or transition.active or not is_instance_valid(selection) or is_instance_valid(loading_view) or is_instance_valid(stage):
		return
	var index = assignments.get(selection.local_player_id, -1)
	if not index is int or not CLASS_CATALOG.has_index(index):
		_restore_selection("The selected character is unavailable.")
		return
	if await transition.run(_show_loading_view.bind(index)) and _is_loading(loading_view):
		_load_stage(loading_view, index)

func _show_loading_view(index: int) -> void:
	loading_layer = CanvasLayer.new()
	loading_layer.name = "StageLoadingLayer"
	loading_layer.layer = 100
	add_child(loading_layer)
	var view = preload("res://scenes/ui/loading/LoadingPreview.tscn").instantiate()
	view.runtime_mode = true
	view.character_name = CLASS_CATALOG.NAMES[index]
	view.scenario_name = biome.scenarios.TIER_NAMES[difficulty_tier]
	view.background_index = LOADING_UI.take_background_index()
	view.party_mode = lan_enabled
	loading_view = view
	loading_layer.add_child(view)
	if is_instance_valid(selection):
		selection.hide()

func _load_stage(view: Control, index: int) -> void:
	var tree := get_tree()
	await tree.process_frame
	if not _is_loading(view): return
	var path := stage_path
	if not ResourceLoader.exists(path, "PackedScene"):
		_restore_selection("%s could not be loaded." % biome.title)
		return
	var map_resources := await LOAD_RESOURCES.load_batch(tree, biome.loading_resources.map_paths(path), view.set_load_progress.bind(0.0, 0.3))
	if not _is_loading(view): return
	var scene := map_resources.get(path) as PackedScene
	if scene == null:
		_restore_selection("%s could not be loaded." % biome.title)
		return
	view.set_task("Building terrain…")
	await tree.process_frame
	if not _is_loading(view): return
	var candidate := scene.instantiate()
	if not candidate is Node2D or not candidate.has_method("activate_character") or not candidate.has_node("Terrain"):
		if is_instance_valid(candidate): candidate.free()
		_restore_selection("%s could not be loaded." % biome.title)
		return
	stage = candidate
	stage.difficulty_tier = difficulty_tier
	stage.scenario_rules = biome.scenarios
	stage.process_mode = Node.PROCESS_MODE_DISABLED
	stage.hide()
	add_child(stage)

	view.set_task("Loading %s assets…" % view.character_name)
	var character_paths := LOAD_RESOURCES.character_paths(index)
	var character_resources := await LOAD_RESOURCES.load_batch(tree, character_paths, view.set_load_progress.bind(0.3, 0.6))
	if not _is_loading(view): return
	if character_resources.is_empty():
		_restore_selection("The selected character's assets could not be loaded.")
		return
	view.set_task("Preparing %s and the HUD…" % view.character_name)
	await tree.process_frame
	if not _is_loading(view): return
	if not stage.activate_character(index):
		_restore_selection("The selected character could not be loaded.")
		return
	var overlay := stage.player.get_node("InGameOverlay") as CanvasLayer
	var overlay_mode := overlay.process_mode
	overlay.process_mode = Node.PROCESS_MODE_DISABLED
	overlay.hide()
	view.set_task("Preparing enemy routes…")
	await tree.process_frame
	if not _is_loading(view): return
	# Only the terrain needs active physics for route queries before play starts.
	stage.get_node("Terrain").process_mode = Node.PROCESS_MODE_ALWAYS
	encounter = preload("res://scripts/stages/ancient_forest/stage1_encounter.gd").new()
	encounter.stage = stage
	encounter.player = stage.player
	encounter.defer_start = true
	encounter.finished.connect(_show_result, CONNECT_ONE_SHOT)
	stage.add_child(encounter)
	while encounter.preparing_navigation:
		await tree.physics_frame
		if not _is_loading(view): return
	if not await _warm_stage_presentation(view): return
	view.set_load_progress(1.0)
	var transition = get_node("/root/HUDTransition")
	if await transition.run(_enter_stage.bind(overlay)):
		stage.process_mode = Node.PROCESS_MODE_INHERIT
		stage.get_node("Terrain").process_mode = Node.PROCESS_MODE_INHERIT
		overlay.process_mode = overlay_mode
	else:
		_restore_selection("The stage could not be opened.")

func _is_loading(view) -> bool:
	return is_inside_tree() and is_instance_valid(view) and view == loading_view

func _warm_stage_presentation(view: Control) -> bool:
	view.set_task("Finishing arena presentation…")
	view.set_load_progress(0.95)
	await get_tree().physics_frame
	if not _is_loading(view): return false
	# Draw the prepared arena under the opaque loader while gameplay is still paused.
	stage.show()
	stage.prepare_presentation()
	stage.player.get_node("InGameOverlay").show()
	await get_tree().process_frame
	if not _is_loading(view): return false
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
	return _is_loading(view)

func _discard_loading_view() -> void:
	if is_instance_valid(loading_layer):
		loading_layer.hide()
		loading_layer.queue_free()
	loading_layer = null
	loading_view = null

func _restore_selection(message: String) -> void:
	_discard_loading_view()
	if is_instance_valid(stage):
		remove_child(stage)
		stage.queue_free()
		stage = null
		encounter = null
	selection.selection_state.set_ready(selection.local_player_id, false)
	selection.show()
	selection.ready_button.grab_focus()
	if not message.is_empty():
		selection._show_popup("notice", message)

func _enter_stage(overlay: CanvasLayer) -> void:
	selection.selection_state.arena_loaded()
	_discard_loading_view()
	stage.show()
	overlay.show()
	stage_entered.emit()
	encounter.begin_play()
	selection.queue_free()
	selection = null
	stage.player.get_node("InGameOverlay").quit_requested.connect(func(_role): _navigate("Map"))

func _show_result(cleared: bool, failure: String) -> void:
	if is_instance_valid(result): return
	var message := failure
	if cleared:
		var status := PROGRESS.record_ancient_forest_clear(progress_path, difficulty_tier)
		if status != OK:
			message = "Unable to save stage progress."
			push_error("Ancient Forest progress: %s" % error_string(status))
	get_node("/root/HUDTransition").run(_present_result.bind(cleared, message))

func _present_result(cleared: bool, message: String) -> void:
	var path := "res://scenes/ui/results/StageClearedPreview.tscn" if cleared else "res://scenes/ui/results/StageFailedPreview.tscn"
	result = load(path).instantiate()
	var view = result.get_node("ResultLayer/ResultPopup")
	view.preview_mode = false
	view.next_available = false
	view.map_available = true
	view.party_mode = lan_enabled
	view.party_host = lan_enabled and lan_session.is_host()
	view.stage_name = biome.title
	view.action_requested.connect(_on_result_action)
	add_child(result)
	view.notice.text = message

func _on_result_action(action: String) -> void:
	if lan_enabled:
		match action:
			"Retry": lan_session.retry_match()
			"Map": lan_session.return_to_lobby()
			"Menu": lan_session.leave_room()
		return
	if action in ["Retry", "Map", "Menu"]:
		_navigate(action)

func _navigate(action: String) -> void:
	var transition = get_node("/root/HUDTransition")
	if navigation_pending or transition.active: return
	navigation_pending = true
	if navigation_requested.get_connections().size() > 0:
		navigation_requested.emit(action)
		return
	match action:
		"Retry": transition.change_scene_to(biome.entry_scene, func(entry: Node):
			entry.configure_biome(biome)
			entry.difficulty_tier = difficulty_tier
			entry.progress_path = progress_path)
		"Map": transition.change_scene_to("res://scenes/ui/map_selection/MapSelectionPreview.tscn", func(map: Node):
			map.progress_path = progress_path)
		"Menu": transition.change_scene_to("res://scenes/Main.tscn", func(menu: Node):
			menu.progress_path = progress_path)
