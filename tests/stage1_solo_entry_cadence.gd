extends SceneTree

func _initialize() -> void:
    run.call_deferred()

func check(condition: bool, message: String) -> bool:
    if not condition:
        push_error(message)
        quit(1)
    return condition

func run() -> void:
    change_scene_to_file("res://scenes/Main.tscn")
    await scene_changed
    var main = current_scene
    main.progress_path = OS.get_environment("TEMP").path_join("solo-cadence-%d.cfg" % OS.get_process_id())
    var transition = root.get_node("HUDTransition")
    main.menu.find_child("Singleplayer", true, false).pressed.emit()
    await transition.finished
    main.map.find_child("AncientForest", true, false).pressed.emit()
    main.map.find_child("Select", true, false).pressed.emit()
    await transition.finished
    var entry = main.solo_stage
    if not check(entry.scene_file_path == "res://scenes/stages/ancient_forest/Stage1Entry.tscn", "Solo map did not open Stage1"): return
    if not check(await preload("res://tests/fixtures/stage1_loading.gd").prepare(entry), "Stage did not finish loading"): return
    var encounter = entry.encounter
    for frame in range(600):
        if not encounter.preparing_navigation: break
        await physics_frame
    if not check(not encounter.preparing_navigation, "Navigation preflight did not finish"): return
    print("Stage1 graph candidate indexes: ", encounter.supported_points)
    encounter.time_left = 0.0
    await physics_frame
    await physics_frame
    if not check(encounter.remaining() == 3 and encounter.undefeated.size() == 1, "First monster not spawned immediately"): return
    var first: int = encounter.previous_point
    var manager = encounter.managers[0]
    if not check(manager.appearance_active and manager.monster_owner.appearance_locked, "Source appearance not started"): return
    await create_timer(0.35).timeout
    if not check(encounter.undefeated.size() == 1, "Second monster started too early"): return
    var window: float = encounter.spawn_wait
    paused = true
    await create_timer(0.22).timeout
    if not check(is_equal_approx(window, encounter.spawn_wait), "Spawn clock advanced on pause"): return
    paused = false
    await create_timer(0.80).timeout
    if not check(encounter.undefeated.size() == 2 and encounter.previous_point != first and manager.appearance_active, "One second cadence, point exclusion, or independent overlap failed"): return
    await create_timer(1.05).timeout
    if not check(not manager.appearance_active and not manager.monster_owner.appearance_locked, "Appearance did not unlock combat"): return
    var origin: Vector2 = entry.stage.player.body.global_position
    var supported: Array = encounter.species_points[0]
    var blocked_point := -1
    for point in supported:
        var spawn_at: Vector2 = encounter._spawn_position(point)
        var vacant: bool = encounter.undefeated.values().all(func(enemy): return enemy.global_position.distance_to(spawn_at) > 96.0)
        if point != encounter.previous_point and spawn_at.distance_to(origin) > 512.0 and vacant:
            blocked_point = point
            break
    if not check(blocked_point >= 0, "No alternative point for waiting test"): return
    encounter.species_points[0] = [encounter.previous_point, blocked_point]
    encounter.pending = [0, 0]
    encounter.spawn_wait = 0.0
    entry.stage.player.body.global_position = encounter._spawn_position(blocked_point)
    await create_timer(0.12).timeout
    if not check(encounter.pending.size() == 2, "Blocked spawn or consecutive point was used"): return
    entry.stage.player.body.global_position = origin
    await create_timer(0.16).timeout
    if not check(encounter.pending.size() == 1 and encounter.previous_point == blocked_point, "Spawn did not resume once without a burst"): return
    entry.stage.player.test_health = 0.0
    await physics_frame
    await physics_frame
    await transition.finished
    if not check(is_instance_valid(entry.result), "Missing failure result"): return
    entry.result.get_node("ResultLayer/ResultPopup").canvas.get_node("Retry").pressed.emit()
    await transition.finished
    var retry = main.solo_stage
    if not check(is_instance_valid(retry) and retry != entry and retry.selection != null and retry.encounter == null, "Retry did not reset to selection"): return
    retry.selection.back_button.pressed.emit()
    await transition.finished
    if not check(main.solo_stage == null and is_instance_valid(main.map) and main.menu_audio[0].playing, "Selection Back did not restore the map and menu audio"): return
    main.map.find_child("AncientForest", true, false).pressed.emit()
    main.map.find_child("Select", true, false).pressed.emit()
    await transition.finished
    var replay = main.solo_stage
    if not check(is_instance_valid(replay) and await preload("res://tests/fixtures/stage1_loading.gd").prepare(replay), "Map replay did not finish loading"): return
    var menu = replay.stage.player.get_node("InGameOverlay")
    menu.open_menu()
    if not check(paused, "In-game menu should pause solo play"): return
    menu.show_view("confirm")
    for button in menu.modal.find_children("*", "Button", true, false):
        if button.text == "Quit Stage":
            button.pressed.emit()
            break
    if not check(transition.active and paused and main.solo_stage == replay, "Quit must close the fade before releasing the paused stage"): return
    await transition.finished
    if not check(not paused and main.solo_stage == null and is_instance_valid(main.map), "Quit Stage did not restore the unpaused map"): return
    main.map.find_child("Back", true, false).pressed.emit()
    await transition.finished
    if not check(main.map == null and is_instance_valid(main.menu), "Map Back did not open the main menu"): return
    print("STAGE1_SOLO_ENTRY_CADENCE_RETRY_OK")
    quit()
