extends SceneTree

var failures := 0
var heard: Array[String] = []

func check(ok: bool, message: String) -> void:
    if not ok:
        failures += 1
        push_error(message)

func _initialize() -> void:
    run.call_deferred()

func run() -> void:
    var qa = load("res://tests/fixtures/class_qa/PaladinSkillQA.tscn").instantiate()
    root.add_child(qa)
    current_scene = qa
    await create_timer(0.3).timeout
    var audio = qa.get_node_or_null("ClassAudio")
    if audio == null:
        check(false, "Paladin audio node missing")
        qa.queue_free()
        quit(1)
        return
    audio.cue_played.connect(func(cue: String): heard.append(cue))
    for cue in audio.cues:
        var stream = load(audio.cues[cue].path)
        check(stream is AudioStreamWAV and stream.get_length() > 0.0 and stream.data.size() > 100, "Playable cue missing: " + cue)
    check(audio.cues.size() == 14, "All 14 documented cues must be present")
    check(qa.get_qa_status().contains("T down") and qa.get_qa_status().contains("Y revive") and qa.get_qa_status().contains("U ghost"), "Non-function debug keys must be displayed")
    for pair in [["qa_down", KEY_T], ["qa_revive", KEY_Y], ["qa_ghost", KEY_U]]:
        var events := InputMap.action_get_events(pair[0])
        check(events.size() == 1 and events[0].physical_keycode == pair[1], "Debug key must match HUD")
    qa.body.global_position = qa.get_node("TestEnemy").global_position + Vector2(-50, 0)
    qa.facing = 1
    qa._release_daggers(Vector2.RIGHT)
    check(heard.count("mace_swing") == 1 and heard.count("mace_hit") == 1, "Successful attack plays swing and hit")
    qa.body.global_position.x -= 300
    qa._release_daggers(Vector2.RIGHT)
    check(heard.count("mace_swing") == 2 and heard.count("mace_hit") == 1, "Miss plays swing without hit")
    qa._begin_paladin(0)
    check(heard.count("guard") == 1, "Guard cue starts on raise")
    qa.cancel_skill()
    qa._begin_paladin(2)
    qa._release_cast(2)
    check(heard.count("oath_cast") == 0 and heard.count("oath_impact") == 0, "An early canceled Oath does not play cast or impact")
    qa.active_slot = 1
    qa.locked_recipient = qa.get_node("TestEnemy")
    qa.body.global_position = qa.locked_recipient.global_position + Vector2(-50, 0)
    qa._deliver_cast()
    check(heard.count("purge") == 1, "Purge sound follows successful strike")
    qa.active_slot = 2
    qa.transition = "rogue_mace_hold"
    qa.target_selector_moved[2] = false
    qa._release_cast(2)
    check(heard.count("oath_cast") == 1, "Valid Divine Oath release plays cast")
    qa._deliver_cast()
    await create_timer(0.45).timeout
    check(heard.count("oath_impact") == 1, "Divine Oath impact follows hammer contact")
    qa._start_banner()
    check(heard.count("banner_entrance") == 1 and heard.count("banner_theme") == 1 and not audio.loop_player.playing, "Banner theme should start once without looping")
    await create_timer(3.0).timeout
    var playing_theme := false
    for player in audio.get_children():
        if player is AudioStreamPlayer and player.get_meta("cue", "") == "banner_theme" and player.playing:
            playing_theme = true
    check(qa.banner_remaining > 0.0 and heard.count("banner_theme") == 1 and not playing_theme, "Theme must finish without repeating while Banner remains active")
    qa.banner_remaining = 0.0
    qa._end_banner()
    check(not audio.loop_player.playing, "Banner must not start a loop at expiry")
    qa._start_banner()
    var reset := InputEventKey.new()
    reset.pressed = true
    reset.physical_keycode = KEY_R
    qa._input(reset)
    var theme_after_reset := false
    for player in audio.get_children():
        if player is AudioStreamPlayer and player.get_meta("cue", "") == "banner_theme" and player.playing:
            theme_after_reset = true
    check(not theme_after_reset and qa.banner_remaining == 0.0, "Reset stops the active Banner theme")
    qa.body.global_position = Vector2(410, 560)
    qa.transition = ""
    await create_timer(0.2).timeout
    check(qa.request_down() and heard.count("down") == 1, "Down cue plays once")
    qa.mode = "downed"
    check(qa.request_revive() and heard.count("revive") == 1, "Successful self-revival plays cue")
    qa.queue_free()
    await process_frame
    await create_timer(0.3).timeout
    print("PALADIN_AUDIO_QA failures: ", failures)
    quit(1 if failures else 0)
