extends Node

signal room_changed(snapshot: Dictionary)
signal discovered_rooms_changed(rooms: Array[Dictionary])
signal connection_failed(message: String)
signal request_rejected(message: String)
signal chat_entry_added(entry: Dictionary)
signal chat_rejected(message: String)

const DEFAULT_PORT := 7777
const PROGRESS := preload("res://scripts/solo_stage_progress.gd")
const PROTOCOL_REVISION := 1
const BUILD_REVISION := "ancient-forest-lan-8"
const DISCOVERY := preload("res://scripts/multiplayer/lan_discovery.gd")
const HOST_ID := 1
const MAX_PLAYERS := 4
const NETWORK_CHANNELS := 4
const BIOMES = preload("res://scripts/biome_catalog.gd")
const MAP_ID := BIOMES.DEFAULT_ID
const CLASS_IDS := preload("res://scripts/character_catalog.gd").IDS
const OPEN_PHASES := ["lobby", "map_list", "map_details"]
const JOIN_MSEC := 5000
const JOIN_FAILED := "Could not reach the host. Check the address and your connection, then try again."
const SELECTION_MSEC := 45000
const COUNTDOWN_MSEC := 5000
const LOAD_MSEC := 60000
const PHASE_LEAD_MSEC := 350
const CHAT_MAX_CHARACTERS := 200
const CHAT_INTERVAL_MSEC := 1000
const CHAT_HISTORY_LIMIT := 50

static var _chat_whitespace := RegEx.create_from_string("(*UCP)\\A\\s+|(?<!\\s)\\s+\\z")

var snapshot: Dictionary = {
	"connected": false, "phase": "", "revision": 0, "players": [], "map_id": MAP_ID,
	"scenario": 0, "eligible": false, "max_tier": 0, "attempt_id": 0, "match_id": 0,
	"deadline": 0, "cleared": false, "message": "", "notice": "",
}
var chat_history: Array[Dictionary] = []
var _peer: ENetMultiplayerPeer
var _hosting := false
var _name := "Player"
var _progress_path := PROGRESS.PATH
var _map_id := MAP_ID
var _forest_cleared := false
var _max_tier := 0
var _phase := ""
var _deadline := 0
var _join_until := 0
var _load_until := 0
var _next_ping := 0
var _clock_offset := 0
var _clock_rtt := 0x7fffffff
var _scenario := 0
var _revision := 0
var _attempt_id := 0
var _match_id := 0
var _match_size := 0
var _notice := ""
var _cleared := false
var _message := ""
var _discovery := DISCOVERY.new(BUILD_REVISION, MAX_PLAYERS)
var _players: Dictionary = {}
var _revealed: Dictionary = {}
var _pending_admission: Dictionary = {}
var _departing: Array[int] = []
var _chat_sequence := 0
var _last_chat_sent: Dictionary[int, int] = {}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var scene_multiplayer := multiplayer as SceneMultiplayer
	scene_multiplayer.server_relay = false
	multiplayer.connected_to_server.connect(_on_connected)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)

static func sanitize_player_name(value: String, fallback := "Player") -> String:
	var cleaned := ""
	for index in value.length():
		var codepoint := value.unicode_at(index)
		if (codepoint >= 48 and codepoint <= 57) or (codepoint >= 65 and codepoint <= 90) or (codepoint >= 97 and codepoint <= 122):
			cleaned += value[index]
			if cleaned.length() == 12:
				break
	return fallback if cleaned.is_empty() else cleaned

func start_discovery() -> Error:
	return _discovery.browse() if _peer == null else ERR_BUSY

func stop_discovery() -> void:
	if _discovery.stop_browsing():
		discovered_rooms_changed.emit(discovered_rooms())

func discovered_rooms() -> Array[Dictionary]:
	return _discovery.rooms()

func configure_identity(player_name: String, progress_path := PROGRESS.PATH) -> void:
	if _peer != null:
		return
	_name = sanitize_player_name(player_name)
	_progress_path = progress_path

func local_addresses() -> PackedStringArray:
	var addresses := PackedStringArray()
	for address in IP.get_local_addresses():
		if not address.contains(":") and not address.begins_with("127.") and not address.begins_with("169.254.") and address != "0.0.0.0":
			addresses.append(address)
	return addresses

func is_host() -> bool:
	return _hosting

func local_peer_id() -> int:
	return multiplayer.get_unique_id() if _peer != null else 0

func latency_msec() -> int:
	if _peer == null or _peer.get_connection_status() != MultiplayerPeer.CONNECTION_CONNECTED or not snapshot.connected:
		return 0
	if not _hosting:
		return _remote_latency_msec(HOST_ID) if _clock_rtt != 0x7fffffff else 0
	var highest := 0
	for id in _players:
		if _can_send_to_guest(id):
			highest = maxi(highest, _remote_latency_msec(id))
	return highest

func _remote_latency_msec(id: int) -> int:
	var remote := _peer.get_peer(id)
	if remote == null or remote.get_state() != ENetPacketPeer.STATE_CONNECTED:
		return 0
	var rtt := remote.get_statistic(ENetPacketPeer.PEER_ROUND_TRIP_TIME)
	return maxi(1, ceili(rtt))

func host_room(port: int = DEFAULT_PORT) -> Error:
	if _peer != null:
		return ERR_BUSY
	if port < 1 or port > 65535:
		return _fail_open(ERR_INVALID_PARAMETER, "Enter a UDP port from 1 to 65535.")
	var peer := ENetMultiplayerPeer.new()
	# The extra transport slot lets a full room tell the joining guest why it was rejected.
	var error := peer.create_server(port, MAX_PLAYERS, NETWORK_CHANNELS)
	if error != OK:
		return _fail_open(error, "Could not host on port %d. Another room may be using it." % port)
	stop_discovery()
	_discovery.host(port)
	_peer = peer
	_hosting = true
	multiplayer.multiplayer_peer = peer
	_players[HOST_ID] = _new_player(HOST_ID, 0, _name)
	_forest_cleared = BIOMES.get_entry(MAP_ID).progress.is_cleared(_progress_path)
	_open_lobby()
	return OK

func join_room(address: String, port: int = DEFAULT_PORT) -> Error:
	if _peer != null:
		return ERR_BUSY
	address = address.strip_edges()
	if not address.is_valid_ip_address() or address.contains(":") or port < 1 or port > 65535:
		return _fail_open(ERR_INVALID_PARAMETER, "Enter the host's local IPv4 address and a valid UDP port.")
	var peer := ENetMultiplayerPeer.new()
	var error := peer.create_client(address, port, NETWORK_CHANNELS)
	if error != OK:
		return _fail_open(error, JOIN_FAILED)
	stop_discovery()
	_peer = peer
	_join_until = Time.get_ticks_msec() + JOIN_MSEC
	multiplayer.multiplayer_peer = peer
	return OK

func leave_room() -> void:
	if _peer == null:
		return
	if _hosting:
		for id in _players:
			if _can_send_to_guest(id):
				_room_closed.rpc_id(id, "The host ended this room.")
		_peer.host.flush()
	_close()

func can_chat() -> bool:
	return (
		_peer != null and _peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED
		and snapshot.connected
		and (snapshot.phase == "lobby" or (snapshot.phase == "playing" and seconds_remaining() == 0.0))
	)

func send_chat_message(text: String) -> bool:
	if _hosting:
		return _accept_chat(HOST_ID, text)
	if not can_chat():
		chat_rejected.emit("Chat is available in the party lobby and during play.")
		return false
	var message := _chat_whitespace.sub(text, "", true)
	var rejection := _chat_message_error(message)
	if not rejection.is_empty():
		chat_rejected.emit(rejection)
		return false
	if rpc_id(HOST_ID, "_submit_chat", message) != OK:
		chat_rejected.emit("Could not send your message to the host.")
		return false
	return true

func start_map() -> void:
	_command("start_map")

func back_map() -> void:
	_command("back_map")

func request_open_map(map_id: StringName) -> void:
	_command("open_map", String(map_id))

func set_scenario(index: int) -> void:
	_command("scenario", index)

func confirm_map() -> void:
	_command("confirm_map")

func set_hovered_class(class_id: StringName) -> void:
	_command("hover", CLASS_IDS.find(class_id))

func set_class_ready(class_id: StringName, is_ready: bool) -> void:
	_command("ready" if is_ready else "unready", CLASS_IDS.find(class_id))

func report_loaded(attempt_id: int) -> void:
	_command("loaded", attempt_id)

func report_load_failed(attempt_id: int, reason: String) -> void:
	_command("load_failed", attempt_id, reason.left(120))

func report_stage_revealed(attempt_id: int) -> void:
	_command("revealed", attempt_id)

func seconds_remaining() -> float:
	return maxf(0.0, float(int(snapshot.deadline) - Time.get_ticks_msec() - _clock_offset) / 1000.0)

func publish_result(cleared: bool, message: String) -> void:
	if not _hosting or _phase != "playing" or seconds_remaining() > 0.0:
		return
	_cleared = cleared
	_message = message.left(240)
	if cleared:
		var biome := BIOMES.get_entry(_map_id)
		var status: Error = biome.progress.record_clear(_progress_path, _scenario)
		if status == OK:
			if _map_id == MAP_ID:
				_forest_cleared = true
			_max_tier = biome.progress.highest_unlocked_tier(_progress_path)
		else:
			_message = "Unable to save the host's stage progress."
			push_error("%s progress: %s" % [biome.title, error_string(status)])
	_set_phase("result")

func retry_match() -> void:
	if not _hosting or _phase != "result":
		return
	if _players.size() < 2 or _players.size() != _match_size:
		_open_lobby("The party changed. Select a map to start another match.")
		return
	_attempt_id += 1
	_begin_loading()

func return_to_lobby() -> void:
	if not _hosting:
		return
	if _phase in ["countdown", "loading", "revealing"] or (_phase == "playing" and seconds_remaining() > 0.0):
		_open_lobby("The host canceled this match.")
	elif _phase in ["map_list", "map_details", "selecting", "result"]:
		_open_lobby()

func _process(_delta: float) -> void:
	var advertised_seats := _players.size() if _hosting and _phase in OPEN_PHASES else 0
	if _discovery.poll(_name, advertised_seats):
		discovered_rooms_changed.emit(discovered_rooms())
	if _peer == null:
		return
	var now := Time.get_ticks_msec()
	if not _hosting:
		if _join_until != 0 and now >= _join_until:
			_close(JOIN_FAILED)
		elif snapshot.connected and now >= _next_ping:
			_next_ping = now + 2000
			_clock_ping.rpc_id(HOST_ID, now)
		return
	for id in _pending_admission.keys():
		if now >= _pending_admission[id]:
			_pending_admission.erase(id)
			_peer.disconnect_peer(id)
	match _phase:
		"selecting":
			if now >= _deadline:
				_auto_lock()
				_begin_countdown()
		"countdown":
			if now >= _deadline:
				_begin_loading()
		"loading", "revealing":
			if now >= _load_until:
				_open_lobby("Loading timed out. The party can try again.")

func _new_player(id: int, seat: int, player_name: String) -> Dictionary:
	return {
		"peer_id": id, "seat": seat, "name": sanitize_player_name(player_name),
		"preview": -1, "locked": -1, "load": "Waiting",
	}

func _ordered_players() -> Array:
	var members := _players.values()
	members.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.seat < b.seat)
	return members

func _first_empty_seat() -> int:
	var occupied := []
	for member in _players.values():
		occupied.append(member.seat)
	for seat in range(1, MAX_PLAYERS):
		if seat not in occupied:
			return seat
	return -1

func _can_send_to_guest(id: int) -> bool:
	if id == HOST_ID or _peer == null or not multiplayer.get_peers().has(id):
		return false
	var remote := _peer.get_peer(id)
	return remote != null and remote.get_state() == ENetPacketPeer.STATE_CONNECTED

func _publish() -> void:
	_revision += 1
	snapshot = {
		"connected": true, "phase": _phase, "revision": _revision, "players": _ordered_players().duplicate(true),
		# Older guests use eligible to enable the map card.
		"map_id": _map_id, "scenario": _scenario, "max_tier": _max_tier, "eligible": true,
		"forest_cleared": _forest_cleared,
		"attempt_id": _attempt_id, "match_id": _match_id, "deadline": _deadline, "notice": _notice,
		"cleared": _cleared, "message": _message,
	}
	for id in _players:
		if _can_send_to_guest(id):
			_receive_snapshot.rpc_id(id, snapshot)
	room_changed.emit(snapshot)

func _set_phase(phase: String, elapsed_msec := 0) -> void:
	_phase = phase
	_deadline = Time.get_ticks_msec() + elapsed_msec if elapsed_msec > 0 else 0
	_publish()

func _open_lobby(notice := "") -> void:
	_notice = notice
	_map_id = MAP_ID
	_max_tier = BIOMES.get_entry(_map_id).progress.highest_unlocked_tier(_progress_path)
	_scenario = 0
	_message = ""
	_cleared = false
	_revealed.clear()
	for player in _players.values():
		player.preview = -1
		player.locked = -1
		player.load = "Waiting"
	_set_phase("lobby")

func _begin_countdown() -> void:
	_match_size = _players.size()
	_set_phase("countdown", COUNTDOWN_MSEC)

func _begin_loading() -> void:
	_load_until = Time.get_ticks_msec() + LOAD_MSEC
	_revealed.clear()
	_cleared = false
	_message = ""
	for player in _players.values():
		player.load = "Loading"
	_set_phase("loading", LOAD_MSEC)

func _auto_lock() -> void:
	# Preserve each valid preference before assigning unused classes to idle seats.
	var members := _ordered_players()
	for player in members:
		if player.locked == -1 and player.preview >= 0 and not _is_class_locked(player.preview):
			player.locked = player.preview
	for player in members:
		if player.locked != -1:
			continue
		for index in CLASS_IDS.size():
			if not _is_class_locked(index):
				player.preview = index
				player.locked = index
				break

func _is_class_locked(index: int) -> bool:
	for player in _players.values():
		if player.locked == index:
			return true
	return false

func _complete_locks() -> bool:
	for member in _players.values():
		if member.locked == -1:
			return false
	return _players.size() >= 2

func _command(command: String, value: Variant = null, reason := "") -> void:
	if _hosting:
		_apply_command(HOST_ID, command, value, reason)
	elif snapshot.connected and _peer != null:
		_send_command.rpc_id(HOST_ID, command, value, reason)

func _apply_command(sender: int, command: String, value: Variant, reason: String) -> void:
	if not _hosting or not _players.has(sender):
		return
	var player: Dictionary = _players[sender]
	match command:
		"start_map":
			if sender == HOST_ID and _phase == "lobby" and _players.size() >= 2:
				_notice = ""
				_set_phase("map_list")
		"back_map":
			if sender == HOST_ID and _phase == "map_details":
				_set_phase("map_list")
			elif sender == HOST_ID and _phase == "map_list":
				_open_lobby()
		"open_map":
			if sender == HOST_ID and _phase == "map_list" and value is String:
				var biome := BIOMES.get_entry(value)
				if biome.get("lan_enabled", false):
					if _map_id != value:
						_map_id = value
						_scenario = 0
					_max_tier = biome.progress.highest_unlocked_tier(_progress_path)
					_set_phase("map_details")
		"scenario":
			if sender == HOST_ID and _phase == "map_details" and value is int and value >= 0 and value <= _max_tier and value != _scenario:
				_scenario = value
				_publish()
		"confirm_map":
			if sender == HOST_ID and _phase == "map_details" and _players.size() >= 2:
				_attempt_id += 1
				_match_id += 1
				_set_phase("selecting", SELECTION_MSEC)
		"hover", "ready", "unready":
			_apply_class_choice(sender, player, command, value)
		"loaded", "load_failed", "revealed":
			_apply_loading(sender, player, command, value, reason)

func _apply_class_choice(sender: int, player: Dictionary, command: String, value: Variant) -> void:
	if _phase != "selecting" or Time.get_ticks_msec() >= _deadline:
		return
	if command == "unready":
		if player.locked != -1:
			player.locked = -1
			_publish()
		return
	if player.locked != -1 or not value is int or value < 0 or value >= CLASS_IDS.size():
		return
	if command == "ready" and _is_class_locked(value):
		_reject(sender, "That class is already locked by another player.")
		return
	player.preview = value
	if command == "ready":
		player.locked = value
		if _complete_locks():
			_begin_countdown()
			return
	_publish()

func _apply_loading(sender: int, player: Dictionary, command: String, attempt: Variant, reason: String) -> void:
	var now := Time.get_ticks_msec()
	if not attempt is int or attempt != _attempt_id or _phase not in ["loading", "revealing"] or now >= _load_until:
		return
	if command == "load_failed":
		_open_lobby("%s could not load. %s" % [player.name, reason.left(120)])
	elif command == "loaded" and _phase == "loading" and player.load != "Ready":
		player.load = "Ready"
		for member in _players.values():
			if member.load != "Ready":
				_publish()
				return
		_set_phase("revealing", PHASE_LEAD_MSEC)
	elif command == "revealed" and _phase == "revealing" and now >= _deadline:
		_revealed[sender] = true
		if _revealed.size() == _players.size():
			_set_phase("playing", PHASE_LEAD_MSEC)

func _reject(id: int, message: String) -> void:
	if id == HOST_ID:
		request_rejected.emit(message)
	else:
		_request_rejected.rpc_id(id, message)

func _chat_message_error(message: String) -> String:
	if message.is_empty():
		return "Enter a message."
	if message.length() > CHAT_MAX_CHARACTERS:
		return "Keep messages to %d characters." % CHAT_MAX_CHARACTERS
	return ""

func _accept_chat(sender: int, text: String) -> bool:
	if not _hosting or not _players.has(sender) or sender in _departing:
		return false
	var now := Time.get_ticks_msec()
	var message := _chat_whitespace.sub(text, "", true)
	var rejection := _chat_message_error(message)
	if not can_chat():
		rejection = "Chat is available in the party lobby and during play."
	elif rejection.is_empty() and now - _last_chat_sent.get(sender, now - CHAT_INTERVAL_MSEC) < CHAT_INTERVAL_MSEC:
		rejection = "Wait one second between messages."
	if not rejection.is_empty():
		if sender == HOST_ID:
			chat_rejected.emit(rejection)
		elif _can_send_to_guest(sender):
			_receive_chat_rejection.rpc_id(sender, rejection)
		return false
	_last_chat_sent[sender] = now
	_broadcast_chat("message", _players[sender].name, message)
	return true

func _broadcast_chat(kind: String, author: String, text: String) -> void:
	var sequence := _chat_sequence + 1
	# Use the same reliable channel as snapshots so admission arrives before chat.
	for id in _players:
		if _can_send_to_guest(id):
			_receive_chat_entry.rpc_id(id, sequence, kind, author, text)
	_append_chat_entry(sequence, kind, author, text)

func _append_chat_entry(sequence: int, kind: String, author: String, text: String) -> void:
	_chat_sequence = sequence
	var entry := {
		"kind": kind, "author": author, "text": text,
		"sequence": sequence, "received_msec": Time.get_ticks_msec(),
	}
	chat_history.append(entry)
	if chat_history.size() > CHAT_HISTORY_LIMIT:
		chat_history.pop_front()
	chat_entry_added.emit(entry)

func _fail_open(error: Error, message: String) -> Error:
	connection_failed.emit(message)
	return error

func _close(message := "") -> void:
	if _peer == null:
		return
	var old_peer := _peer
	_peer = null
	_hosting = false
	_discovery.stop_hosting()
	_phase = ""
	_join_until = 0
	_next_ping = 0
	_clock_offset = 0
	_clock_rtt = 0x7fffffff
	_players.clear()
	_pending_admission.clear()
	_departing.clear()
	chat_history.clear()
	_last_chat_sent.clear()
	_chat_sequence = 0
	multiplayer.multiplayer_peer = null
	old_peer.close()
	snapshot = {
		"connected": false, "phase": "", "revision": 0, "players": [], "map_id": MAP_ID,
		"scenario": 0, "eligible": false, "max_tier": 0, "attempt_id": 0, "match_id": 0,
		"deadline": 0, "cleared": false, "message": "", "notice": message,
	}
	room_changed.emit(snapshot)
	if not message.is_empty():
		connection_failed.emit(message)

func _on_connected() -> void:
	if _peer != null and not _hosting:
		_hello.rpc_id(HOST_ID, PROTOCOL_REVISION, BUILD_REVISION, _name, Time.get_ticks_msec())

func _on_connection_failed() -> void:
	if not _hosting:
		_defer_close(JOIN_FAILED)

func _on_server_disconnected() -> void:
	if _hosting:
		return
	var message := "The host disconnected." if snapshot.connected else "The host disconnected before you could join. Check that both devices use the same game build."
	_defer_close(message)

func _defer_close(message: String) -> void:
	var closing_peer := _peer
	if closing_peer == null:
		return
	(func():
		if _peer == closing_peer:
			_close(message)
	).call_deferred()

func _on_peer_connected(id: int) -> void:
	if _hosting and not _players.has(id):
		_pending_admission[id] = Time.get_ticks_msec() + JOIN_MSEC

func _on_peer_disconnected(id: int) -> void:
	if not _hosting:
		return
	_pending_admission.erase(id)
	if not _players.has(id):
		return
	_departing.append(id)
	if _departing.size() == 1:
		_flush_departures.call_deferred()

func _flush_departures() -> void:
	var departed := PackedStringArray()
	for id in _departing:
		if _players.has(id):
			departed.append(_players[id].name)
			_players.erase(id)
			_last_chat_sent.erase(id)
	_departing.clear()
	if not _hosting or departed.is_empty():
		return
	var playing_now := _phase == "playing" and seconds_remaining() == 0.0
	for player_name in departed:
		_broadcast_chat("system", "", "%s left the game" % player_name if playing_now else "%s left the lobby" % player_name)
	var committed := _phase in ["countdown", "loading", "revealing"] or (_phase == "playing" and not playing_now)
	if committed or (_phase in ["map_list", "map_details", "selecting"] and _players.size() < 2):
		_open_lobby("%s left the party." % ", ".join(departed))
	elif _phase == "selecting" and _complete_locks():
		_begin_countdown()
	else:
		_publish()

@rpc("any_peer", "call_remote", "reliable")
func _hello(protocol: int, build: String, player_name: String, sent: int) -> void:
	var sender := multiplayer.get_remote_sender_id()
	if not _hosting or not _pending_admission.has(sender):
		return
	var rejection := ""
	if protocol != PROTOCOL_REVISION or build != BUILD_REVISION:
		rejection = "The host and guest need the same game build."
	elif _phase not in OPEN_PHASES:
		rejection = "This party is already preparing or playing a match."
	var seat := _first_empty_seat()
	if seat == -1 and rejection.is_empty():
		rejection = "The party is full."
	if not rejection.is_empty():
		_room_closed.rpc_id(sender, rejection)
		# Leave enough time for a lost rejection packet to be retried by ENet.
		_pending_admission[sender] = Time.get_ticks_msec() + 2000
		return
	_pending_admission.erase(sender)
	_players[sender] = _new_player(sender, seat, player_name)
	_clock_reply.rpc_id(sender, sent, Time.get_ticks_msec())
	_publish()

@rpc("authority", "call_remote", "reliable")
func _receive_snapshot(value: Dictionary) -> void:
	if _peer == null or _hosting or int(value.revision) <= int(snapshot.revision):
		return
	_join_until = 0
	snapshot = value
	room_changed.emit(snapshot)

@rpc("any_peer", "call_remote", "reliable")
func _send_command(command: String, value: Variant, reason: String) -> void:
	_apply_command(multiplayer.get_remote_sender_id(), command, value, reason)

@rpc("any_peer", "call_remote", "reliable")
func _submit_chat(text: String) -> void:
	_accept_chat(multiplayer.get_remote_sender_id(), text)

@rpc("authority", "call_remote", "reliable")
func _receive_chat_entry(sequence: int, kind: String, author: String, text: String) -> void:
	if _peer != null and not _hosting and snapshot.connected and sequence > _chat_sequence:
		_append_chat_entry(sequence, kind, author, text)

@rpc("authority", "call_remote", "reliable")
func _receive_chat_rejection(message: String) -> void:
	if _peer != null and not _hosting and snapshot.connected:
		chat_rejected.emit(message)

@rpc("any_peer", "call_remote", "reliable")
func _clock_ping(sent: int) -> void:
	var sender := multiplayer.get_remote_sender_id()
	if _hosting and _players.has(sender):
		_clock_reply.rpc_id(sender, sent, Time.get_ticks_msec())

@rpc("authority", "call_remote", "reliable")
func _clock_reply(sent: int, host_msec: int) -> void:
	var now := Time.get_ticks_msec()
	var rtt := now - sent
	if _peer != null and not _hosting and rtt >= 0 and rtt <= _clock_rtt:
		_clock_rtt = rtt
		_clock_offset = host_msec - (sent + (rtt >> 1))

@rpc("authority", "call_remote", "reliable")
func _room_closed(message: String) -> void:
	if not _hosting:
		_defer_close(message)

@rpc("authority", "call_remote", "reliable")
func _request_rejected(message: String) -> void:
	if _peer != null and not _hosting:
		request_rejected.emit(message)
