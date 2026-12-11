extends RefCounted

const PORT := 7778
const QUERY_INTERVAL_USEC := 1000000
const LATENCY_TTL_USEC := 2000000
const ROOM_TTL_USEC := 3000000
const MAX_PACKETS_PER_POLL := 32

var _build: String
var _capacity: int
var _discovery_port: int
var _host_socket := PacketPeerUDP.new()
var _browser_socket := PacketPeerUDP.new()
var _game_port := 0
var _next_query_usec := 0
var _queries: Dictionary[String, int] = {}
var _rooms: Dictionary[String, Dictionary] = {}

func _init(build: String, capacity: int, discovery_port := PORT) -> void:
	_build = build
	_capacity = capacity
	_discovery_port = discovery_port

func host(game_port: int) -> void:
	_game_port = game_port
	if _host_socket.bind(_discovery_port, "0.0.0.0") == OK:
		_host_socket.set_broadcast_enabled(true)

func stop_hosting() -> void:
	_host_socket.close()

func browse() -> Error:
	if _browser_socket.is_bound():
		return OK
	var error := _browser_socket.bind(0, "0.0.0.0")
	if error == OK:
		_browser_socket.set_broadcast_enabled(true)
		_browser_socket.set_dest_address("255.255.255.255", _discovery_port)
		_next_query_usec = 0
	return error

func stop_browsing() -> bool:
	_browser_socket.close()
	_queries.clear()
	var had_rooms := not _rooms.is_empty()
	_rooms.clear()
	return had_rooms

func rooms() -> Array[Dictionary]:
	return _rooms.values().duplicate(true)

func poll(host_name: String, occupied: int) -> bool:
	if _host_socket.is_bound():
		_reply_to_queries(host_name, occupied)
	if not _browser_socket.is_bound():
		return false

	var now := Time.get_ticks_usec()
	for token in _queries.keys():
		if now - _queries[token] >= ROOM_TTL_USEC:
			_queries.erase(token)
	if now >= _next_query_usec:
		_next_query_usec = now + QUERY_INTERVAL_USEC
		var token := "%08x" % randi()
		_queries[token] = now
		_browser_socket.put_packet(("Q|%s|%s" % [_build, token]).to_ascii_buffer())

	var changed := false
	for index in MAX_PACKETS_PER_POLL:
		if _browser_socket.get_available_packet_count() == 0:
			break
		var parts := _read_packet(_browser_socket)
		if _browser_socket.get_packet_port() == _discovery_port and _record_reply(parts, _browser_socket.get_packet_ip(), Time.get_ticks_usec()):
			changed = true
	return _expire(now) or changed

func _reply_to_queries(host_name: String, occupied: int) -> void:
	for index in MAX_PACKETS_PER_POLL:
		if _host_socket.get_available_packet_count() == 0:
			break
		var parts := _read_packet(_host_socket)
		if occupied == 0 or parts.size() != 3 or parts[0] != "Q" or parts[1] != _build:
			continue
		var token := parts[2]
		if token.length() != 8 or not token.is_valid_hex_number():
			continue
		var reply := "R|%s|%s|%d|%d|%s" % [_build, token, _game_port, occupied, host_name]
		if _host_socket.set_dest_address(_host_socket.get_packet_ip(), _host_socket.get_packet_port()) == OK:
			_host_socket.put_packet(reply.to_ascii_buffer())

func _read_packet(socket: PacketPeerUDP) -> PackedStringArray:
	var bytes := socket.get_packet()
	if bytes.is_empty() or bytes.size() > 96:
		return PackedStringArray()
	return bytes.get_string_from_ascii().split("|", true, 6)

func _record_reply(parts: PackedStringArray, address: String, now: int) -> bool:
	if parts.size() != 6 or parts[0] != "R" or parts[1] != _build or not _queries.has(parts[2]):
		return false
	if not address.is_valid_ip_address() or ":" in address or not parts[3].is_valid_int() or not parts[4].is_valid_int() or parts[5].length() > 12:
		return false
	var port := int(parts[3])
	var seats := int(parts[4])
	if port < 1 or port > 65535 or seats < 1 or seats > _capacity:
		return false
	var key := "%s:%d" % [address, port]
	var sent := _queries[parts[2]]
	if _rooms.has(key) and _rooms[key].sent_usec >= sent:
		return false
	_rooms[key] = {
		"endpoint": key, "address": address, "port": port, "name": parts[5], "seats": seats,
		"latency_msec": maxi(1, ceili((now - sent) / 1000.0)),
		"seen_usec": now, "sent_usec": sent,
	}
	return true

func _expire(now: int) -> bool:
	var changed := false
	for key in _rooms.keys():
		var room := _rooms[key]
		var age: int = now - room.seen_usec
		if age >= ROOM_TTL_USEC:
			_rooms.erase(key)
			changed = true
		elif age >= LATENCY_TTL_USEC and room.latency_msec != 0:
			room.latency_msec = 0
			changed = true
	return changed
