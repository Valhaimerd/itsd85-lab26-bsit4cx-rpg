extends Node

const BIOMES = preload("res://scripts/biome_catalog.gd")

const LAN_STAGE_PHASES := ["selecting", "countdown", "loading", "revealing", "playing", "result"]

var menu: Control
var map: Control
var menu_audio: Array[AudioStreamPlayer] = []
var solo_stage: Node
var lan_stage: Node
var lan_session: Node
var lan_join_address := ""
var lan_message := ""
var biome_descriptors := BIOMES.ENTRIES
var progress_path := preload("res://scripts/solo_stage_progress.gd").PATH
var mobile_safe_area := Rect2i()

func _ready() -> void:
    lan_session = get_node("/root/LanSession")
    lan_session.room_changed.connect(_on_lan_room_changed)
    lan_session.connection_failed.connect(_on_lan_connection_failed)
    show_menu("main")
    if OS.has_feature("mobile"):
        mobile_safe_area = DisplayServer.get_display_safe_area()
        var safe_area_timer := Timer.new()
        safe_area_timer.process_mode = Node.PROCESS_MODE_ALWAYS
        safe_area_timer.wait_time = 0.1
        safe_area_timer.autostart = true
        safe_area_timer.timeout.connect(func(): _refresh_mobile_safe_area(DisplayServer.get_display_safe_area()))
        add_child(safe_area_timer)
    for path in ["res://assets/audio/menu/campfire_ambience.mp3", "res://assets/audio/menu/campfire_music_2.mp3"]:
        var stream := (load(path) as AudioStreamMP3).duplicate() as AudioStreamMP3
        stream.loop = true
        var player := AudioStreamPlayer.new()
        player.stream = stream
        player.bus = "Music"
        if path.ends_with("campfire_ambience.mp3"):
            player.volume_linear = 0.4
        else:
            player.volume_linear = 1.5
        add_child(player)
        menu_audio.append(player)
        player.play()

func _refresh_mobile_safe_area(area: Rect2i) -> void:
    if not area.has_area() or area == mobile_safe_area:
        return
    mobile_safe_area = area
    # Flipping between landscape directions can move the cutout without resizing the window.
    get_viewport().size_changed.emit()

func stop_menu_audio() -> void:
    for player in menu_audio:
        player.stop()

func _resume_menu_audio() -> void:
    for player in menu_audio:
        if not player.playing:
            player.play()

func _remove_solo_stage() -> void:
    if not is_instance_valid(solo_stage): return
    remove_child(solo_stage)
    solo_stage.queue_free()
    solo_stage = null

func show_menu(page: String) -> void:
    _remove_map()
    _remove_menu()
    menu = load("res://scenes/ui/menu/MenuFlow.tscn").instantiate()
    menu.initial_page = page
    menu.join_address = lan_join_address
    menu.lan_message = lan_message
    menu.progress_path = progress_path
    menu.configure_lan(lan_session)
    var transition = get_node("/root/HUDTransition")
    menu.singleplayer_requested.connect(func(): transition.run(show_map.bind("main")))
    add_child(menu)
    _resume_menu_audio()

func show_map(return_page: String) -> void:
    _remove_menu()
    map = load("res://scenes/ui/map_selection/MapSelectionPreview.tscn").instantiate()
    map.biome_descriptors = biome_descriptors
    map.progress_path = progress_path
    var transition = get_node("/root/HUDTransition")
    map.selection_cancelled.connect(func(): transition.run(show_menu.bind(return_page)))
    map.map_selected.connect(_start_solo)
    add_child(map)
    _resume_menu_audio()

func _remove_menu() -> void:
    if is_instance_valid(menu):
        lan_join_address = menu.join_address
        remove_child(menu)
        menu.queue_free()
        menu = null

func _remove_map() -> void:
    if is_instance_valid(map):
        remove_child(map)
        map.queue_free()
        map = null

func _on_lan_room_changed(snapshot: Dictionary) -> void:
    if bool(snapshot.get("connected", false)):
        lan_message = ""
    _route_lan.call_deferred()

func _on_lan_connection_failed(message: String) -> void:
    lan_message = message

func _route_lan() -> void:
    var snapshot: Dictionary = lan_session.snapshot
    var phase := str(snapshot.get("phase", ""))
    var lan_map := is_instance_valid(map) and map.lan_session != null
    var active_stage := is_instance_valid(lan_stage)
    if phase in ["map_list", "map_details"] and lan_map:
        map.apply_lan_snapshot(snapshot)
        return
    if phase in ["", "lobby"] and not lan_map and not active_stage:
        return
    if phase not in ["", "lobby", "map_list", "map_details"] and active_stage:
        return
    var transition = get_node("/root/HUDTransition")
    if transition.active:
        if not transition.finished.is_connected(_route_lan):
            transition.finished.connect(_route_lan, CONNECT_ONE_SHOT)
        return
    transition.run(_apply_lan_route)

func _apply_lan_route() -> void:
    var snapshot: Dictionary = lan_session.snapshot
    var phase := str(snapshot.get("phase", ""))
    if phase in ["", "lobby"]:
        if is_instance_valid(lan_stage):
            lan_stage.release_lan_inputs()
            remove_child(lan_stage)
            lan_stage.queue_free()
            lan_stage = null
        var notice := str(snapshot.get("notice", ""))
        if not notice.is_empty():
            lan_message = notice
        if phase == "lobby":
            show_menu("host" if lan_session.is_host() else "party")
        else:
            show_menu("multiplayer")
    elif phase in ["map_list", "map_details"]:
        _remove_menu()
        _remove_map()
        map = load("res://scenes/ui/map_selection/MapSelectionPreview.tscn").instantiate()
        map.biome_descriptors = biome_descriptors
        map.configure_lan(lan_session)
        add_child(map)
    elif phase in LAN_STAGE_PHASES and not is_instance_valid(lan_stage):
        _remove_menu()
        _remove_map()
        lan_stage = BIOMES.create_entry(snapshot.get("map_id", ""), biome_descriptors)
        if lan_stage == null: return
        lan_stage.name = "LanStageEntry"
        lan_stage.configure_lan()
        lan_stage.stage_entered.connect(stop_menu_audio)
        add_child(lan_stage)

func _start_solo(map_id: String, tier: int) -> void:
    if BIOMES.get_entry(map_id, biome_descriptors).is_empty() or not is_instance_valid(map): return
    get_node("/root/HUDTransition").run(_open_solo_from_map.bind(tier, map_id))

func _open_solo_from_map(tier: int, map_id: String) -> void:
    if not is_instance_valid(map): return
    _remove_map()
    _open_solo(tier, map_id)

func _open_solo(tier := 0, map_id := BIOMES.DEFAULT_ID) -> void:
    _resume_menu_audio()
    solo_stage = BIOMES.create_entry(map_id, biome_descriptors)
    if solo_stage == null: return
    solo_stage.progress_path = progress_path
    solo_stage.difficulty_tier = tier
    solo_stage.navigation_requested.connect(_request_solo_navigation)
    solo_stage.stage_entered.connect(stop_menu_audio)
    add_child(solo_stage)

func _request_solo_navigation(action: String) -> void:
    get_node("/root/HUDTransition").run(_finish_solo_navigation.bind(action))

func _finish_solo_navigation(action: String) -> void:
    var tier: int = solo_stage.difficulty_tier if is_instance_valid(solo_stage) else 0
    var map_id: String = solo_stage.biome.id if is_instance_valid(solo_stage) else BIOMES.DEFAULT_ID
    _remove_solo_stage()
    match action:
        "Retry": _open_solo(tier, map_id)
        "Menu": show_menu("main")
        "Map": show_map("main")

