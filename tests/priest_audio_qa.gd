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
    var qa = load("res://tests/fixtures/class_qa/PriestSkillQA.tscn").instantiate()
    root.add_child(qa)
    current_scene = qa
    await create_timer(0.3).timeout
    var audio = qa.get_node_or_null("ClassAudio")
    if audio == null:
        check(false, "Priest audio node missing")
        qa.queue_free()
        quit(1)
        return
    audio.cue_played.connect(func(cue: String): heard.append(cue))
    check(audio.cues.size() == 14, "All 14 documented cues must be present")
    for cue in audio.cues:
        var stream = load(audio.cues[cue].path)
        check(stream is AudioStreamWAV and stream.get_length() > 0.0 and stream.data.size() > 100, "Playable cue missing: " + cue)
    check(qa.get_qa_status().contains("T down") and qa.get_qa_status().contains("Y revive") and qa.get_qa_status().contains("U ghost"), "Non-function shortcuts must be displayed")
    for pair in [["qa_down", KEY_T], ["qa_revive", KEY_Y], ["qa_ghost", KEY_U]]:
        var events := InputMap.action_get_events(pair[0])
        check(events.size() == 1 and events[0].physical_keycode == pair[1], "Debug key must match HUD")
    qa.body.global_position = qa.get_node("TestEnemy").global_position + Vector2(-50, 0)
    qa.facing = 1
    qa._release_daggers(Vector2.RIGHT)
    check(heard.count("staff_swing") == 1 and heard.count("staff_hit") == 1, "Attack plays swing and hit")
    qa.body.global_position.x -= 350
    qa._release_daggers(Vector2.RIGHT)
    check(heard.count("staff_swing") == 2 and heard.count("staff_hit") == 1, "Miss plays swing without hit")
    qa._begin_cast(0)
    check(heard.count("formation") == 1, "Formation starts at preparation")
    qa._release_cast(0)
    check(heard.count("release") == 0 and heard.count("radiant") == 0, "Early cancellation has no release or impact")
    qa._begin_cast(0)
    qa.transition = "rogue_priest_hold"
    qa.target_selector_moved[0] = false
    qa._release_cast(0)
    qa._deliver_cast()
    check(heard.count("release") == 1 and heard.count("radiant") == 1, "Self Radiant uses release and recipient impact")
    qa.locked_recipient = qa.living_allies[0]
    qa.locked_recipient.health = 100.0
    qa._deliver_cast()
    check(heard.count("radiant") == 2, "Radiant on a full-health ally still plays its impact")
    qa.locked_recipient = qa.get_node("TestEnemy")
    qa._deliver_cast()
    check(heard.count("radiant") == 3, "Radiant enemy hit plays its impact")
    qa._cancel_cast()
    await create_timer(3.0).timeout
    qa._begin_cast(1)
    qa.transition = "rogue_priest_channel"
    qa._launch_bolt()
    qa._launch_bolt()
    check(heard.count("release") == 2, "Penance uses one release cue per channel")
    qa.penance_impact(qa.body.global_position + Vector2(150, -40), qa.get_node("TestEnemy"))
    check(heard.count("penance") == 1, "Penance impact cue")
    qa._cancel_cast()
    await create_timer(3.0).timeout
    qa._begin_cast(2)
    qa.transition = "rogue_priest_hold"
    qa._release_cast(2)
    qa._deliver_cast()
    check(heard.count("circle") == 1, "Healing circle plays at delivery")
    qa._cancel_cast()
    qa._begin_cast(3)
    qa.transition = "rogue_priest_hold"
    qa._release_cast(3)
    qa._deliver_cast()
    check(heard.count("barrier") == 1, "Barrier plays on creation")
    qa._cancel_cast()
    var reset := InputEventKey.new()
    reset.pressed = true
    reset.physical_keycode = KEY_R
    qa._input(reset)
    check(qa.barrier_left == 0.0, "R resets Barrier and fixtures")
    var damage := InputEventKey.new()
    damage.pressed = true
    damage.physical_keycode = KEY_L
    qa._input(damage)
    check(qa.living_allies[0].health == 30.0, "L damages the living allies")
    qa.body.global_position = Vector2(410, 560)
    await create_timer(0.2).timeout
    check(qa.request_down() and heard.count("down") == 1, "Down cue")
    qa.mode = "downed"
    check(qa.request_revive() and heard.count("revive") == 1, "Self-revive cue")
    qa.queue_free()
    await process_frame
    await create_timer(0.3).timeout
    print("PRIEST_AUDIO_QA failures: ", failures)
    quit(1 if failures else 0)
