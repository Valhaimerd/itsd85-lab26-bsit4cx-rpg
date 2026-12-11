extends SceneTree

const PROGRESS := preload("res://scripts/solo_stage_progress.gd")

func _initialize() -> void:
    run.call_deferred()

func check(condition: bool, message: String) -> bool:
    if not condition:
        push_error(message)
        quit(1)
    return condition

func run() -> void:
    var args := OS.get_cmdline_user_args()
    var adds_first := "adds-first" in args
    var tier := 2 if "pitch-black" in args else (1 if "dark" in args else 0)
    var maximum := 600 + 200 * tier
    var wave_count: int = [8, 12, 15][tier]
    var progress_path := OS.get_environment("TEMP").path_join("stage1-progression-%d.cfg" % OS.get_process_id())
    for clear_tier in range(tier):
        if not check(PROGRESS.record_ancient_forest_clear(progress_path, clear_tier) == OK, "Could not seed prerequisite difficulty"): return
    if "standalone-retry" in args:
        await check_standalone_retry(progress_path, tier)
        return
    if not check(ProjectSettings.get_setting("application/run/main_scene") == "res://scenes/Main.tscn", "Main must be the production entry"): return
    change_scene_to_file("res://scenes/Main.tscn")
    await scene_changed
    var main = current_scene
    var transition = root.get_node("HUDTransition")
    main.progress_path = progress_path
    main.menu.find_child("Singleplayer", true, false).pressed.emit()
    await transition.finished
    if not check(main.map.forest_cleared == (tier > 0), "Incorrect initial completion badge"): return
    main.map.find_child("AncientForest", true, false).pressed.emit()
    main.map.difficulty_slider.value = tier
    main.map.find_child("Select", true, false).pressed.emit()
    await transition.finished
    var entry = main.solo_stage
    if not check(is_instance_valid(entry) and entry.difficulty_tier == tier, "Menu did not carry the logical tier to character selection"): return
    for player in main.menu_audio:
        if not check(player.playing, "Menu audio stopped at character selection"): return
    entry.selection.ready_button.pressed.emit()
    if not check(await preload("res://tests/fixtures/stage1_loading.gd").wait_for_loading_view(entry) and entry.encounter == null, "Loading did not start after solo confirmation"): return
    if not check(entry.loading_view.scenario_name == ["Dim", "Dark", "Pitch Black"][tier], "Loading screen lost the selected scenario name"): return
    for player in main.menu_audio:
        if not check(player.playing, "Menu audio stopped during loading"): return
    if not check(await preload("res://tests/fixtures/stage1_loading.gd").wait_for_entry(entry), "Stage did not finish loading"): return
    var encounter = entry.encounter
    if not check(encounter.wave == 0 and encounter.waves.size() == wave_count and encounter.cinematic.forest.playing, "Opening, difficulty schedule and forest audio"): return
    for player in main.menu_audio:
        if not check(not player.playing, "Menu audio overlapped the forest ambience"): return
    var boss = encounter.boss.monster_owner
    if not check(boss.health == maximum and boss.max_health == maximum and boss.sprite.animation == "awaken" and boss.sprite.frame == 0 and not boss.sprite.is_playing() and boss.damage_area.collision_layer == 0, "Dormant boss or its tier HP is incorrect"): return
    var opening_time: float = encounter.time_left
    paused = true
    await create_timer(0.15).timeout
    if not check(encounter.time_left == opening_time, "Opening timer advanced during pause"): return
    paused = false
    for frame in range(600):
        if not encounter.preparing_navigation: break
        await physics_frame
    if not check(not encounter.preparing_navigation, "Navigation was not prepared before wave simulation"): return
    if "quit-stage" in args:
        var previous_scale_mode := root.content_scale_mode
        if not OS.has_feature("mobile"):
            preload("res://scripts/terrain_environment_builder.gd").use_mobile_render_resolution(entry.stage)
        encounter.time_left = 0.0
        await physics_frame
        await physics_frame
        if not check(encounter.wave == 1 and encounter.undefeated.size() == 1, "Quit test needs a living wave monster"): return
        var outcomes: Array[bool] = []
        encounter.finished.connect(func(cleared: bool, _error: String): outcomes.append(cleared))
        var overlay = entry.stage.player.get_node("InGameOverlay")
        overlay.open_menu()
        overlay.show_view("confirm")
        overlay.request_quit()
        await transition.finished
        if not check(outcomes.is_empty() and PROGRESS.highest_unlocked_ancient_forest_tier(progress_path) == tier and FileAccess.file_exists(progress_path) == (tier > 0), "Quitting recorded an encounter outcome"): return
        if not check(main.solo_stage == null and not is_instance_valid(entry) and is_instance_valid(main.map) and not paused, "Quit Stage did not return to an unpaused map"): return
        if not OS.has_feature("mobile") and not check(root.content_scale_mode == previous_scale_mode, "Quit Stage did not restore window scaling"): return
        if not check(main.map.page == "selection" and main.map.forest_cleared == (tier > 0) and main.menu_audio[0].playing, "Quit Stage did not restore map selection and menu audio"): return
        if FileAccess.file_exists(progress_path): DirAccess.remove_absolute(progress_path)
        print("STAGE1_ENCOUNTER_QUIT_OK")
        quit()
        return
    if "failure" in args or "retry" in args:
        entry.stage.player.take_test_damage(1000.0)
        await physics_frame
        await physics_frame
        await transition.finished
        if not check(is_instance_valid(entry.result) and entry.result.get_node("ResultLayer/ResultPopup").failed and PROGRESS.highest_unlocked_ancient_forest_tier(progress_path) == tier and FileAccess.file_exists(progress_path) == (tier > 0), "Failure must show the failed result without saving a clear"): return
        if "retry" in args:
            entry.result.get_node("ResultLayer/ResultPopup").canvas.get_node("Retry").pressed.emit()
            await transition.finished
            if not check(not is_instance_valid(entry) and is_instance_valid(main.solo_stage) and main.solo_stage.difficulty_tier == tier, "Retry lost the locked-in tier"): return
            print("STAGE1_ENCOUNTER_RETRY_OK")
        else:
            if not await return_to_map(main, entry, tier > 0): return
            print("STAGE1_ENCOUNTER_FAILURE_OK")
        if FileAccess.file_exists(progress_path): DirAccess.remove_absolute(progress_path)
        quit()
        return
    for expected in range(1, wave_count + 1):
        encounter.time_left = 0.0
        await physics_frame
        await physics_frame
        var final_wave := expected == wave_count
        if not check(encounter.wave == expected and encounter.undefeated.size() == (0 if final_wave else 1), "Unexpected starting spawn count on wave %d" % expected): return
        if not check(encounter.remaining() == encounter.waves[expected - 1].size(), "Wave roster count mismatch"): return
        if final_wave:
            if not check(encounter.cinematic.active and not encounter.panel.visible and boss.appearance_locked, "Entrance freeze and HUD"): return
            for frame in range(360):
                if not encounter.cinematic.active: break
                await physics_frame
            if not check(not encounter.cinematic.active and encounter.panel.visible and not boss.appearance_locked and encounter.cinematic.battle.playing and entry.stage.get_viewport().get_camera_2d() == entry.stage.player.get_node("Camera2D"), "Entrance did not restore gameplay"): return
            if not check(encounter.panel.hp.max_value == maximum and encounter.panel.hp.value == maximum and encounter.panel.hp_text.text == "%d / %d" % [maximum, maximum], "Final-wave boss HUD did not use tier HP"): return
            if not check(encounter.spawn_wait > 0.9 and encounter.undefeated.is_empty(), "Adds spawned before the entrance ended"): return
            await create_timer(0.4).timeout
            if not check(encounter.undefeated.is_empty(), "First add skipped the entrance grace period"): return
            if not adds_first:
                if not await finish_boss(entry, true, maximum): return
                if not check(PROGRESS.highest_unlocked_ancient_forest_tier(progress_path) == tier, "Boss defeat alone unlocked a tier"): return
            else:
                var cap := 2 if tier == 0 else 3
                for frame in range(120):
                    if encounter.undefeated.size() == cap: break
                    encounter.spawn_wait = 0.0
                    await physics_frame
                var queued: int = encounter.pending.size()
                encounter.spawn_wait = 0.0
                await physics_frame
                if not check(queued > 0 and encounter.pending.size() == queued and encounter.undefeated.size() == cap, "Final add cap failed"): return
        for i in range(300):
            if encounter.remaining() <= 0: break
            for monster in encounter.undefeated.values():
                if is_instance_valid(monster):
                    if monster.appearance_locked: monster.get_parent()._finish_appearance()
                    monster.receive_test_hit(10000.0)
            encounter.spawn_wait = 0.0
            await physics_frame
        if not check(encounter.remaining() == 0, "Required regular monsters did not clear"): return
        if final_wave and adds_first:
            if not check(entry.result == null and boss.alive, "Adds cleared stage before Leshen"): return
            if not await finish_boss(entry, false, maximum): return
        await physics_frame
        await physics_frame
    if transition.active:
        await transition.finished
    if not check(is_instance_valid(entry.result), "Stage result missing"): return
    var popup = entry.result.get_node("ResultLayer/ResultPopup")
    if not check(not popup.failed and not popup.next_available, "Wrong result state"): return
    var progress := ConfigFile.new()
    if not check(progress.load(entry.progress_path) == OK and progress.get_value("solo", "ancient_forest_cleared", false) and progress.get_value("solo", PROGRESS.CLEARED_TIER_KEY) == tier, "Cleared tier not saved"): return
    if not await return_to_map(main, entry, true): return
    DirAccess.remove_absolute(progress_path)
    print("STAGE1_ENCOUNTER_ADDS_FIRST_OK" if adds_first else "STAGE1_ENCOUNTER_BOSS_FIRST_OK")
    quit()

func check_standalone_retry(progress_path: String, tier: int) -> void:
    var packed := load("res://scenes/ui/map_selection/MapSelectionPreview.tscn") as PackedScene
    var preview = packed.instantiate()
    preview.progress_path = progress_path
    change_scene_to_node(preview)
    await scene_changed
    preview.show_details()
    preview.difficulty_slider.value = tier
    preview.find_child("Select", true, false).pressed.emit()
    preview._snap_difficulty(0)
    var transition := root.get_node("HUDTransition")
    await transition.finished
    var entry = current_scene
    if not check(entry.difficulty_tier == tier and entry.progress_path == progress_path, "Standalone selection lost tier or progress path"): return
    entry._navigate("Retry")
    await transition.finished
    if not check(not is_instance_valid(entry) and current_scene.difficulty_tier == tier and current_scene.progress_path == progress_path, "Standalone Retry lost tier or progress path"): return
    if FileAccess.file_exists(progress_path): DirAccess.remove_absolute(progress_path)
    print("STAGE1_STANDALONE_RETRY_OK")
    quit()

func finish_boss(entry: Node, expect_adds: bool, maximum: int) -> bool:
    var encounter = entry.encounter
    encounter.boss.monster_owner.receive_test_hit(maximum + 1.0)
    await physics_frame
    if not check(encounter.paused_for_death and not encounter.panel.visible and entry.result == null, "Boss death prematurely ended the run"): return false
    await create_timer(3.6).timeout
    if not expect_adds:
        var transition = root.get_node("HUDTransition")
        if transition.active:
            await transition.finished
        return check(encounter.death_shot_done and is_instance_valid(entry.result), "Missing result after final boss shot")
    return check(encounter.death_shot_done and encounter.panel.visible and encounter.panel.title.text == "LESHEN" and encounter.panel.hp.value == 0 and encounter.panel.hp_text.text == "0 / %d" % maximum and encounter.remaining() > 0 and not encounter.cinematic.battle.playing, "Boss HUD and resumed combat")

func return_to_map(main: Node, entry: Node, cleared: bool) -> bool:
    var popup = entry.result.get_node("ResultLayer/ResultPopup")
    var map_button: Button = popup.canvas.get_node("Map")
    if not check(not map_button.disabled, "Map action must be available on results"): return false
    map_button.pressed.emit()
    await root.get_node("HUDTransition").finished
    if not check(main.solo_stage == null and not is_instance_valid(entry) and is_instance_valid(main.map), "Result Map did not clean up the old stage and open the map"): return false
    return check(main.map.forest_cleared == cleared and main.map.page == "selection" and main.menu_audio[0].playing, "Returned map did not reflect solo progress or resume menu audio")
