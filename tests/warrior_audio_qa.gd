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
    var qa = load("res://tests/fixtures/class_qa/WarriorSkillQA.tscn").instantiate()
    root.add_child(qa)
    current_scene = qa
    await create_timer(0.4).timeout
    var audio = qa.get_node_or_null("WarriorAudio")
    if not audio:
        check(false, "Warrior audio must exist")
        qa.queue_free()
        quit(1)
        return
    audio.cue_played.connect(func(name: String): heard.append(name))
    for key in audio.cues:
        var stream = load(audio.cues[key].path)
        check(stream is AudioStream and stream.get_length() > 0.0, "Playable nonempty audio required: " + key)
        if stream is AudioStreamWAV:
            check(stream.data.size() > 100, "Imported WAV must contain audio samples: " + key)
    check(AudioServer.get_bus_index("SFX") >= 0 and audio.loop_player.bus == "SFX", "Warrior cues must use the SFX bus")
    var sfx_bus := AudioServer.get_bus_index("SFX")
    AudioServer.set_bus_mute(sfx_bus, true)
    audio.play_cue("land")
    var one_shot = audio.get_child(audio.get_child_count() - 1)
    check(one_shot is AudioStreamPlayer and one_shot.bus == "SFX" and AudioServer.is_bus_mute(sfx_bus), "Mute must affect one-shot cues through the shared bus")
    AudioServer.set_bus_mute(sfx_bus, false)
    heard.clear()
    check(qa.get_qa_status().contains("T down") and qa.get_qa_status().contains("Y revive") and qa.get_qa_status().contains("U ghost"), "Down, revive and ghost shortcuts must be displayed")
    for entry in [["qa_down", KEY_T], ["qa_revive", KEY_Y], ["qa_ghost", KEY_U]]:
        var events := InputMap.action_get_events(entry[0])
        check(events.size() == 1 and events[0].physical_keycode == entry[1], "Warrior debug action must use its displayed non-function key")
    qa.body.global_position = qa.get_node("TestEnemy").global_position + Vector2(-50, 0)
    qa.facing = 1
    qa._deliver_basic_hit()
    check(heard.count("axe_swing") == 1 and heard.count("axe_hit") == 1, "A successful swing needs swing and hit cues")
    qa.body.global_position.x -= 300
    qa._deliver_basic_hit()
    check(heard.count("axe_swing") == 2 and heard.count("axe_hit") == 1, "A missed swing must not play a hit")
    qa._begin_skill(0)
    check(audio.loop_player.playing and heard.count("whirlwind_loop") == 1, "Whirlwind loop should start")
    qa.body.global_position = qa.get_node("TestEnemy").global_position + Vector2(-50, 0)
    qa._hit_enemy(5.0, false, true)
    check(heard.count("whirlwind_hit") == 1, "Whirlwind hit should sound on confirmed contact")
    qa._end_whirlwind(false)
    check(not audio.loop_player.playing, "Whirlwind loop should stop")
    qa._spawn_throw()
    check(heard.count("throw_release") == 1, "Throw should sound at projectile release")
    qa.body.global_position = qa.get_node("TestEnemy").global_position + Vector2(-140, 0)
    qa.throw_direction = Vector2.RIGHT
    qa.facing = 1
    qa._spawn_throw()
    await create_timer(0.7).timeout
    check(heard.count("throw_impact") >= 1, "Throw impact should sound on projectile contact")
    qa._begin_skill(2)
    check(heard.count("wild_charge") == 1, "Wild Charge cue should play as casting begins")
    qa.cancel_skill()
    for player in audio.get_children():
        if player is AudioStreamPlayer and player.get_meta("cue", "") == "wild_charge":
            check(not player.playing, "Canceling Wild Charge should stop its sound")
    qa._begin_skill(2)
    qa._animation_finished(qa.current)
    check(heard.count("wild_charge") == 2, "Wild Charge completion must not replay its sound")
    qa._begin_skill(3)
    check(heard.count("berserker") == 1, "Berserker cue should play as casting begins")
    qa.cancel_skill()
    for player in audio.get_children():
        if player is AudioStreamPlayer and player.get_meta("cue", "") == "berserker":
            check(not player.playing, "Canceling Berserker should stop its sound")
    qa._begin_skill(3)
    qa.preparation_elapsed = qa.preparation_total - 0.01
    qa._update_timers(0.02)
    check(heard.count("berserker") == 2, "Berserker completion must not replay its sound")
    qa.body.global_position = Vector2(410, 560)
    await create_timer(0.2).timeout
    Input.action_press("qa_dash")
    await create_timer(0.05).timeout
    Input.action_release("qa_dash")
    check(heard.count("dash") == 1, "Dash sound should play on actual dash")
    await create_timer(0.35).timeout
    Input.action_press("qa_jump")
    await create_timer(0.05).timeout
    Input.action_release("qa_jump")
    check(heard.count("jump") == 1, "Jump sound should play on takeoff")
    await create_timer(1.2).timeout
    check(heard.count("land") >= 1, "Landing sound should play on ground contact")
    qa._update_timers(maxf(qa.wild_left, qa.berserk_left))
    var damage_key := InputEventKey.new()
    damage_key.pressed = true
    damage_key.physical_keycode = KEY_H
    var before_hit: float = qa.test_health
    qa._input(damage_key)
    check(is_equal_approx(qa.test_health, before_hit - 18.0), "H should apply the hit after Warrior Armor")
    var reset_key := InputEventKey.new()
    reset_key.pressed = true
    reset_key.physical_keycode = KEY_R
    qa._input(reset_key)
    check(is_equal_approx(qa.test_health, qa.max_health), "R should reset test health")
    check(qa.request_down(), "Down test action should succeed while grounded")
    check(heard.count("down") == 1, "Down cue should play once")
    qa.mode = "downed"
    check(qa.request_revive(), "Revive test action should succeed while downed")
    check(heard.count("revive") == 1, "Warrior revival cue should play on successful revive")
    qa.queue_free()
    await process_frame
    var other = load("res://tests/fixtures/class_qa/ArcaneMageSkillQA.tscn").instantiate()
    root.add_child(other)
    await process_frame
    check(other.get_node_or_null("WarriorAudio") == null, "Other character QA scenes must not play Warrior sounds")
    other.queue_free()
    await process_frame
    await create_timer(0.3).timeout
    print("WARRIOR_AUDIO_QA failures: ", failures)
    quit(1 if failures else 0)
