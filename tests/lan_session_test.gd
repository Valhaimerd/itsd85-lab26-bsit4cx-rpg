extends SceneTree

const DISCOVERY := preload("res://scripts/multiplayer/lan_discovery.gd")
const LATENCY := preload("res://scripts/multiplayer/lan_latency.gd")
const SESSION_PATH := "res://scripts/multiplayer/lan_session.gd"
const PROGRESS := preload("res://scripts/solo_stage_progress.gd")
var failure := ""
var admission_failure := ""

func _initialize() -> void:
	_run.call_deferred()

func check(condition: bool, description: String) -> bool:
	if not condition:
		push_error(description)
		quit(1)
	return condition

func wait_until(predicate: Callable, timeout_msec := 3000) -> bool:
	var deadline := Time.get_ticks_msec() + timeout_msec
	while not predicate.call() and Time.get_ticks_msec() < deadline:
		await process_frame
	return predicate.call()

func session_on(branch_name: String) -> Node:
	var branch := Node.new()
	branch.name = branch_name
	root.add_child(branch)
	set_multiplayer(SceneMultiplayer.new(), branch.get_path())
	var session: Node = load(SESSION_PATH).new()
	session.name = "LanSession"
	branch.add_child(session)
	session._discovery = DISCOVERY.new(session.BUILD_REVISION, session.MAX_PLAYERS, 32000 + OS.get_process_id() % 8000)
	return session

func start_test_countdown(host: Node, guest: Node) -> bool:
	host.start_map()
	host.request_open_map(&"ancient_forest")
	host.confirm_map()
	if not await wait_until(func(): return guest.snapshot.phase == "selecting"):
		return false
	host.set_class_ready(&"warrior", true)
	guest.set_class_ready(&"priest", true)
	return await wait_until(func(): return guest.snapshot.phase == "countdown")

func check_lobby_chat(host: Node, guest: Node) -> bool:
	if not check(host.has_method("can_chat") and host.has_method("send_chat_message"), "LAN session cannot send party chat"): return false
	if not check(host.can_chat() and guest.can_chat() and host.chat_history.is_empty() and guest.chat_history.is_empty(), "Newly admitted lobby should allow chat with empty history"): return false
	var local_rejections: Array[String] = []
	host.chat_rejected.connect(func(message: String): local_rejections.append(message))
	var guest_rejections: Array[String] = []
	guest.chat_rejected.connect(func(message: String): guest_rejections.append(message))
	var received: Array[Dictionary] = []
	guest.chat_entry_added.connect(func(entry: Dictionary): received.append(entry))
	if not check(not host.send_chat_message(" \t\n\u3000") and not host.send_chat_message("界".repeat(201)) and local_rejections.size() == 2, "Blank and overlength chat should be rejected locally"): return false
	guest._submit_chat.rpc_id(1, " ")
	guest._submit_chat.rpc_id(1, "界".repeat(201))
	if not check(await wait_until(func(): return guest_rejections.size() == 2) and host.chat_history.is_empty(), "Host did not reject invalid remote chat requests"): return false
	var text := "[b]你好🙂[/b]"
	var sent_at := Time.get_ticks_msec()
	if not check(host.send_chat_message("\u3000" + text + "  "), "Host could not send chat with markup-like Unicode text"): return false
	if not check(not host.send_chat_message("Too quickly") and local_rejections.size() == 3, "Host rate limit accepted consecutive messages"): return false
	if not check(guest.send_chat_message("界".repeat(200)) and guest.send_chat_message("Too quickly"), "Guest could not submit chat requests"): return false
	if not check(await wait_until(func(): return received.size() == 2 and guest_rejections.size() == 3) and host.chat_history.size() == 2, "Guest chat or host rate rejection did not reach peers"): return false
	for entries in [received, host.chat_history]:
		if not check(entries[0].kind == "message" and entries[0].author == "Host99" and entries[0].text == text, "First chat entry did not preserve literal text and roster name"): return false
		if not check(entries[1].author == "Guest0123456" and entries[1].text == "界".repeat(200), "Guest chat did not preserve the host's roster name or 200-character message"): return false
		if not check(entries[0].sequence == 1 and entries[1].sequence == 2 and entries[0].received_msec >= sent_at and entries[1].received_msec >= entries[0].received_msec, "Chat delivery had incorrect sequence or receipt times"): return false
	return true

func check_discovery_expiration_and_latency() -> bool:
	var discovery := DISCOVERY.new("build-test", 4)
	discovery._queries["00000001"] = 1000
	discovery._queries["00000002"] = 1001000
	var reply := PackedStringArray(["R", "wrong-build", "00000001", "7777", "1", "Host"])
	if not check(not discovery._record_reply(reply, "192.168.0.1", 1500) and discovery.rooms().is_empty(), "Reply for an unrecognized build should be ignored"):
		return false
	reply[1] = "build-test"
	if not check(discovery._record_reply(reply, "192.168.0.1", 1500) and discovery.rooms()[0].latency_msec == 1, "Sub-millisecond latency did not round up"):
		return false
	if not check(not discovery._record_reply(reply, "192.168.0.1", 1550), "Repeating a reply should not refresh its measurement"):
		return false
	if not check(discovery._record_reply(reply, "192.168.0.2", 1600) and discovery.rooms().size() == 2, "Distinct source endpoints should create two cards"):
		return false
	reply[2] = "00000002"
	reply[4] = "2"
	if not check(discovery._record_reply(reply, "192.168.0.1", 1201000) and discovery.rooms()[0].latency_msec == 200 and discovery.rooms()[0].seats == 2, "A newer matched reply should refresh latency and seats"):
		return false
	if not check(discovery._expire(2001600) and discovery.rooms()[1].latency_msec == 0, "Missed samples should show neutral latency before card expiry"):
		return false
	discovery._queries["00000003"] = 2001000
	reply[2] = "00000003"
	if not check(discovery._record_reply(reply, "192.168.0.1", 2099001) and discovery.rooms()[0].latency_msec == 99, "Fresh replies should reflect latency recovery"):
		return false
	if not check(discovery._expire(3001600) and discovery.rooms().size() == 1, "Unrefreshed endpoint should expire independently"):
		return false
	return check(
		LATENCY.color(99) != LATENCY.color(100) and LATENCY.color(100) == LATENCY.color(199)
		and LATENCY.color(199) != LATENCY.color(200) and LATENCY.color(0) != LATENCY.color(1)
		and LATENCY.text(200) == "200 ms" and LATENCY.text(0) == "–",
		"Latency badge thresholds or neutral text were wrong"
	)

func _run() -> void:
	if not check_discovery_expiration_and_latency(): return
	if not check(ResourceLoader.exists(SESSION_PATH), "LAN session implementation missing"): return
	var host = session_on("Host")
	var guest = session_on("Guest")
	var late = session_on("Late")
	var fourth = session_on("Fourth")
	var overflow = session_on("Overflow")
	var after_lock = session_on("AfterLock")
	var outdated = session_on("Outdated")
	var browser = session_on("Browser")
	var port := 21000 + OS.get_process_id() % 10000
	var progress_path := OS.get_environment("TEMP").path_join("lan-session-%d.cfg" % OS.get_process_id())
	if not check(PROGRESS.record_ancient_forest_clear(progress_path) == OK, "Could not seed a Dim clear"): return
	host.configure_identity(" Hóo-s_t!99 ", progress_path)
	guest.configure_identity("Guest")
	late.configure_identity("Late")
	fourth.configure_identity("¤ ! ☾")
	guest.connection_failed.connect(func(message: String): failure = message)
	overflow.connection_failed.connect(func(message: String): admission_failure = message)
	after_lock.connection_failed.connect(func(message: String): admission_failure = message)
	outdated.connection_failed.connect(func(message: String): admission_failure = message)
	guest.multiplayer.connected_to_server.disconnect(guest._on_connected)
	guest.multiplayer.connected_to_server.connect(func():
		if guest.has_method("_submit_chat"):
			guest._submit_chat.rpc_id(1, "Before admission")
		guest._hello.rpc_id(1, guest.PROTOCOL_REVISION, guest.BUILD_REVISION, "G_uest0123456789Z", Time.get_ticks_msec())
	)
	outdated.multiplayer.connected_to_server.disconnect(outdated._on_connected)
	outdated.multiplayer.connected_to_server.connect(func():
		outdated._hello.rpc_id(1, outdated.PROTOCOL_REVISION, "ancient-forest-lan-2", "Outdated", Time.get_ticks_msec())
	)
	if not check(guest.join_room("invalid-host", port) == ERR_INVALID_PARAMETER and not failure.is_empty(), "Invalid host address did not get actionable feedback"): return
	if not check(browser.has_method("start_discovery"), "LAN session has no party discovery"): return
	if not check(browser.start_discovery() == OK and browser.discovered_rooms().is_empty(), "Browsing without a host should start empty"): return
	if not check(host.host_room(port) == OK and host.latency_msec() == 0, "Hosting failed or produced a latency sample in an empty room"): return
	if not check(await wait_until(func(): return browser.discovered_rooms().size() == 1), "Broadcast did not discover the host"): return
	var room: Dictionary = browser.discovered_rooms()[0]
	if not check(room.name == "Host99" and room.port == port and room.seats == 1 and room.address.is_valid_ip_address() and room.latency_msec >= 1, "Discovered host name, endpoint, seat count, or round-trip latency was wrong"): return
	if not check(guest.join_room(room.address, room.port) == OK, "Could not use the discovered ENet endpoint"): return
	if not check(await wait_until(func(): return guest.snapshot.players.size() == 2), "Guest did not receive admitted lobby snapshot"): return
	if not check(guest.snapshot.players[1].name == "Guest0123456", "Host did not sanitize a guest name at admission"): return
	if not await check_lobby_chat(host, guest): return
	if not check(await wait_until(func(): return guest.latency_msec() > 0 and host.latency_msec() > 0), "Live ENet latency was unavailable after admission"): return
	var channels_received: Array[int] = []
	guest.multiplayer.peer_packet.connect(func(_id: int, packet: PackedByteArray): channels_received.append(int(packet[0])))
	for channel in [1, 2, 3]:
		var error: Error = host.multiplayer.send_bytes(PackedByteArray([channel]), guest.local_peer_id(), MultiplayerPeer.TRANSFER_MODE_RELIABLE, channel)
		if not check(error == OK, "ENet could not send on gameplay channel %d" % channel): return
	if not check(await wait_until(func(): return channels_received.size() == 3), "Dedicated gameplay channels did not deliver packets"): return
	if not check(outdated.join_room("127.0.0.1", port) == OK, "Outdated client could not test the handshake"): return
	if not check(await wait_until(func(): return admission_failure.contains("same game build")) and host.snapshot.players.size() == 2, "Version mismatch admitted a guest"): return
	if not check(guest.snapshot.forest_cleared and guest.snapshot.max_tier == 1, "Guest did not receive the host's Dark unlock"): return
	host.start_map()
	if not check(await wait_until(func(): return guest.snapshot.phase == "map_list"), "Map list did not synchronize"): return
	guest.request_open_map(&"ancient_forest")
	await create_timer(0.12).timeout
	if not check(host.snapshot.phase == "map_list" and guest.snapshot.phase == "map_list", "Guest was allowed to open shared map details"): return
	host.request_open_map(&"ancient_forest")
	if not check(await wait_until(func(): return guest.snapshot.phase == "map_details"), "Host map choice did not open shared map details"): return
	var phase_rejections: Array[String] = []
	guest.chat_rejected.connect(func(message: String): phase_rejections.append(message))
	guest._submit_chat.rpc_id(1, "During map browsing")
	if not check(await wait_until(func(): return phase_rejections.size() == 1) and host.chat_history.size() == 2, "Host accepted a remote chat request outside an allowed phase"): return
	guest.set_scenario(1)
	await create_timer(0.08).timeout
	if not check(guest.snapshot.scenario == 0, "Guest was allowed to change scenario"): return
	host.set_scenario(1)
	if not check(late.join_room("127.0.0.1", port) == OK, "Late peer transport failed"): return
	if not check(await wait_until(func(): return late.snapshot.phase == "map_details" and late.snapshot.scenario == 1), "Late join missed current details and scenario"): return
	if not check(late.chat_history.is_empty() and not late.can_chat() and not host.can_chat(), "Browsing must block chat, and a late guest must not receive old history"): return
	if not check(fourth.join_room("127.0.0.1", port) == OK, "Fourth peer transport failed"): return
	if not check(await wait_until(func(): return fourth.snapshot.players.size() == 4), "Fourth seat was not admitted"): return
	if not check(fourth.snapshot.players[3].name == "Player", "Invalid characters did not fall back to Player"): return
	if not check(await wait_until(func(): return browser.discovered_rooms().size() == 1 and browser.discovered_rooms()[0].seats == 4), "One card must track occupied seats, including a full party in map details"): return
	admission_failure = ""
	if not check(overflow.join_room("127.0.0.1", port) == OK, "Overflow peer could not test admission"): return
	if not check(await wait_until(func(): return admission_failure.contains("party is full")), "Full party did not send a clear rejection"): return
	fourth.leave_room()
	if not check(await wait_until(func(): return host.snapshot.players.size() == 3), "Fourth seat did not leave"): return
	if not check(fourth.chat_history.is_empty() and await wait_until(func(): return late.chat_history.size() == 1 and guest.chat_history.size() == 3), "Lobby departure did not reach the remaining party exactly once"): return
	if not check(late.chat_history[0].kind == "system" and late.chat_history[0].author == "" and late.chat_history[0].text == "Player left the lobby" and late.chat_history[0].sequence == 3, "Lobby departure text, roster name, or sequence was wrong"): return
	host.confirm_map()
	if not check(await wait_until(func(): return late.snapshot.phase == "selecting") and guest.seconds_remaining() > 42.0 and guest.seconds_remaining() <= 45.0, "Host-clock selection failed"): return
	if not check(await wait_until(func(): return browser.discovered_rooms().is_empty(), 3300), "The preparing room should stop replying and expire"): return
	admission_failure = ""
	if not check(after_lock.join_room("127.0.0.1", port) == OK, "Locked party admission test could not connect"): return
	if not check(await wait_until(func(): return admission_failure.contains("already preparing"), 5500) and host.snapshot.players.size() == 3, "Selection should reject a late connection with the preparing message (%s)" % admission_failure): return
	late.leave_room()
	if not check(await wait_until(func(): return host.snapshot.players.size() == 2), "Selection roster did not remove a departing guest"): return
	host.set_class_ready(&"warrior", true)
	guest.request_rejected.connect(func(message: String): failure = message)
	failure = ""
	guest.set_class_ready(&"warrior", true)
	if not check(await wait_until(func(): return not failure.is_empty()), "Duplicate class lock was not rejected"): return
	guest.set_hovered_class(&"priest")
	if not check(await wait_until(func(): return host.snapshot.players[1].preview == 4), "Hover choice did not reach host"): return
	host._deadline = Time.get_ticks_msec()
	if not check(await wait_until(func(): return guest.snapshot.phase == "countdown") and guest.seconds_remaining() > 4.0 and guest.snapshot.players[1].locked == 4, "Selection expiry did not auto-lock hovered class and begin shared countdown"): return
	if not check(not guest.snapshot.has("modifiers"), "Party countdown still publishes modifiers"): return
	guest.set_class_ready(&"rogue", false)
	host._deadline = Time.get_ticks_msec()
	if not check(await wait_until(func(): return guest.snapshot.phase == "loading"), "Countdown did not lead into loading"): return
	var attempt: int = host.snapshot.attempt_id
	host.report_loaded(attempt)
	guest.report_loaded(attempt - 1)
	await create_timer(0.08).timeout
	if not check(host.snapshot.phase == "loading", "Stale readiness bypassed load barrier"): return
	guest.report_loaded(attempt)
	if not check(await wait_until(func(): return guest.snapshot.phase == "revealing"), "Readiness did not schedule stage reveal"): return
	host.report_stage_revealed(attempt)
	guest.report_stage_revealed(attempt)
	await create_timer(0.08).timeout
	if not check(host.snapshot.phase == "revealing", "Early reveal acknowledgments bypassed the scheduled fade"): return
	if not check(await wait_until(func(): return host.seconds_remaining() <= 0.0), "Reveal schedule did not reach its deadline"): return
	host.report_stage_revealed(attempt)
	await create_timer(0.08).timeout
	if not check(host.snapshot.phase == "revealing", "Incomplete reveal bypassed start barrier"): return
	guest.report_stage_revealed(attempt)
	if not check(await wait_until(func(): return guest.snapshot.phase == "playing") and not host.can_chat() and not guest.can_chat(), "Chat must stay disabled through the shared start deadline"): return
	if not check(await wait_until(func(): return host.can_chat() and guest.can_chat()), "Chat did not become available in active play"): return
	if not check(await wait_until(func(): return guest.chat_history.size() == 4) and host.send_chat_message("In the forest") and await wait_until(func(): return guest.chat_history.size() == 5), "Pre-match history and arena chat must share one history"): return
	host.publish_result(true, "Clear")
	if not check(await wait_until(func(): return guest.snapshot.phase == "result") and guest.snapshot.cleared, "Host result did not reach guest"): return
	if not check(not host.can_chat() and not guest.can_chat() and guest.chat_history.size() == 5, "Result must preserve history with sending disabled"): return
	if not check(guest.snapshot.max_tier == 2 and PROGRESS.highest_unlocked_ancient_forest_tier(progress_path) == 2, "Clearing Dark did not save and share the Pitch Black unlock"): return
	host.retry_match()
	if not check(await wait_until(func(): return guest.snapshot.phase == "loading" and guest.snapshot.attempt_id > attempt) and not guest.snapshot.has("modifiers"), "Retry did not start a new unmodified attempt"): return
	if not check(not guest.can_chat() and guest.chat_history.size() == 5 and guest.chat_history.back().text == "In the forest", "Retry erased the party history or allowed chat during loading"): return
	guest.report_load_failed(guest.snapshot.attempt_id, "Lost test asset")
	if not check(await wait_until(func(): return host.snapshot.phase == "lobby") and host.snapshot.notice.contains("Lost test asset"), "Load failure did not return the party to lobby"): return
	if not check(await wait_until(func(): return guest.can_chat()) and guest.chat_history.size() == 5, "Returning to the lobby lost chat history"): return
	if not check(await start_test_countdown(host, guest), "Lobby could not start a clean match after load failure"): return
	host.return_to_lobby()
	if not check(await wait_until(func(): return guest.snapshot.phase == "lobby" and guest.snapshot.notice.contains("canceled")), "Host cancellation did not return the guest to lobby"): return
	if not check(await start_test_countdown(host, guest), "Lobby could not start a clean match after cancellation"): return
	host._deadline = Time.get_ticks_msec()
	if not check(await wait_until(func(): return guest.snapshot.phase == "loading"), "Loading timeout case never entered loading"): return
	host._load_until = Time.get_ticks_msec()
	if not check(await wait_until(func(): return guest.snapshot.phase == "lobby" and guest.snapshot.notice.contains("timed out")), "Host loading timeout did not cleanly cancel the attempt"): return
	if not check(late.join_room("127.0.0.1", port) == OK and fourth.join_room("127.0.0.1", port) == OK, "Could not reopen all seats for disconnect coverage"): return
	if not check(await wait_until(func(): return host.snapshot.players.size() == 4), "Departing peers did not rejoin"): return
	if not check(await wait_until(func(): return fourth.can_chat() and late.can_chat()) and late.chat_history.is_empty() and fourth.chat_history.is_empty(), "Rejoining admitted guests kept old chat history"): return
	host._set_phase("playing")
	if not check(await wait_until(func(): return late.can_chat() and fourth.can_chat()), "Disconnect fixture could not enter active play"): return
	late.leave_room()
	fourth.leave_room()
	if not check(await wait_until(func(): return guest.snapshot.players.size() == 2), "Simultaneous guest departures left a stale roster"): return
	if not check(await wait_until(func(): return guest.chat_history.size() == 7) and host.chat_history.size() == 7, "Active departures should add one entry per guest on each remaining peer"): return
	var departures: Array[String] = []
	for entry in guest.chat_history.slice(-2):
		if not check(entry.kind == "system", "Active departure was not a system entry"): return
		departures.append(entry.text)
	departures.sort()
	if not check(departures == ["Late left the game", "Player left the game"], "Active departure text did not use the departed roster names"): return
	for index in 50:
		host._broadcast_chat("system", "", "Retention entry %d" % index)
	if not check(await wait_until(func(): return guest.chat_history.back().sequence == 57), "Retained entries did not arrive in sequence"): return
	if not check(guest.chat_history.size() == 50 and host.chat_history.size() == 50 and guest.chat_history.front().sequence == 8 and host.chat_history.front().sequence == 8, "History did not retain exactly the newest 50 entries"): return
	failure = ""
	host.leave_room()
	if not check(await wait_until(func(): return guest.snapshot.phase.is_empty() and not failure.is_empty()), "Host departure did not clean up guest state"): return
	if not check(host.chat_history.is_empty() and guest.chat_history.is_empty() and not host.can_chat() and not guest.can_chat(), "Disband did not clear history and disable chat"): return
	if not check(guest.host_room(port) == OK, "Guest could not host after cleanup"): return
	if not check(guest.send_chat_message("A new party") and guest.chat_history.size() == 1 and guest.chat_history[0].sequence == 1, "New party inherited old chat state"): return
	guest.leave_room()
	if not check(host.host_room(port) == OK and host.snapshot.max_tier == 2, "Reopening the room lost the saved unlock"): return
	if not check(await wait_until(func(): return not browser.discovered_rooms().is_empty()), "The reopened room did not resume advertising"): return
	host.leave_room()
	if not check(await wait_until(func(): return browser.discovered_rooms().is_empty(), 3300), "A closed room should expire after three seconds without a reply"): return
	browser.stop_discovery()
	DirAccess.remove_absolute(progress_path)
	print("LAN_SESSION_OK")
	quit()
