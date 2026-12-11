extends SceneTree

func _initialize() -> void:
    run.call_deferred()

func check(ok: bool, reason: String) -> bool:
    if not ok:
        push_error(reason)
        quit(1)
    return ok

func capture(name: String) -> void:
    if "capture" not in OS.get_cmdline_user_args(): return
    await RenderingServer.frame_post_draw
    var frame := root.get_texture().get_image()
    var width := mini(frame.get_width(), 520)
    frame.get_region(Rect2i((frame.get_width() - width) / 2, 0, width, mini(175, frame.get_height()))).save_png(OS.get_environment("TEMP").path_join("stage1_wave_bar_%s.png" % name))

func run() -> void:
    var entry = load("res://scenes/stages/ancient_forest/Stage1Entry.tscn").instantiate()
    root.add_child(entry)
    await process_frame
    if not check(await preload("res://tests/fixtures/stage1_loading.gd").prepare(entry), "Stage did not finish loading"): return
    var encounter = entry.encounter
    for frame in range(600):
        if not encounter.preparing_navigation: break
        await physics_frame
    if not check(not encounter.preparing_navigation, "Navigation preflight did not finish"): return
    var panel = encounter.panel
    encounter.time_left = 0.0
    await physics_frame
    await physics_frame
    if not check(panel.hp.max_value == 3 and panel.hp.value == 3 and encounter.pending.size() == 2, "Wave bar must start full while spawns are pending"): return
    if not check(panel.title.text == "WAVE 1 / 8 • 04:00", "Regular waves must start at 04:00"): return
    await create_timer(0.38).timeout
    await capture("full")
    encounter.active_wave_time_left = 0.0
    await physics_frame
    await physics_frame
    if not check(panel.pursuit_label.text == "Pursuit active" and panel.hp.get_theme_stylebox("fill") == panel.pursuit_fill
            and panel.hp.max_value == 3 and panel.hp.value == 3, "Pursuit must turn the bar red and carry the same enemy count"): return
    await capture("pursuit")
    encounter.wave_time_left = 59.9
    encounter._update_panel()
    if not check(panel.title.text.ends_with("01:00"), "Wave clock should round up at the minute boundary"): return
    for remaining: int in [2, 1, 0]:
        for monster in encounter.undefeated.values():
            monster.get_parent()._finish_appearance()
            monster.receive_test_hit(10000)
        await physics_frame
        await physics_frame
        if not check(panel.hp.value == remaining, "One defeat must remove one enemy from the bar"): return
        if remaining == 0:
            break
        if remaining == 1:
            if not check(panel.hp_text.text == "1 enemy remaining", "Last enemy count must use the singular"): return
            await capture("partial")
        encounter.spawn_wait = 0.0
        await physics_frame
        await physics_frame
        if not check(panel.hp.value == remaining and encounter.pending.size() == remaining - 1, "Spawning itself must leave the bar unchanged"): return
    if not check(panel.hp.value == 0 and "CLEARED" in panel.title.text and not panel.pursuit_label.visible
            and panel.hp.get_theme_stylebox("fill") != panel.pursuit_fill, "Clearing a wave must restore the normal bar"): return
    await capture("empty")
    encounter.time_left = 0.0
    await physics_frame
    await physics_frame
    if not check(panel.hp.max_value == 4 and panel.hp.value == 4, "Next wave must refill against its own roster size"): return
    if not check(panel.title.text.ends_with("04:00"), "The next wave must reset its clock"): return
    if "capture" in OS.get_cmdline_user_args():
        encounter.set_physics_process(false)
        panel.show_stage_boss(encounter.boss.monster_owner, 10, 22, false, 960)
        panel.prepare_presentation()
        await capture("boss")
    var outcomes: Array[Array] = []
    encounter.finished.connect(func(cleared: bool, reason: String): outcomes.append([cleared, reason]))
    encounter.wave_time_left = 0.0
    encounter._physics_process(0.0)
    encounter._physics_process(0.0)
    if not check(encounter.state == encounter.State.FINISHED and outcomes == [[false, "Time expired."]],
            "An uncleared regular wave must trigger one defeat at zero"): return
    var transition: Node = root.get_node("HUDTransition")
    for frame in range(200):
        if is_instance_valid(entry.result) and not transition.active:
            break
        await process_frame
    if not check(is_instance_valid(entry.result) and entry.result.get_node("ResultLayer/ResultPopup").notice.text == "Time expired.",
            "The regular wave timeout must finish opening the Stage Failed result"): return
    entry.queue_free()
    await process_frame
    print("STAGE1_WAVE_ENEMY_BAR_OK")
    quit()
