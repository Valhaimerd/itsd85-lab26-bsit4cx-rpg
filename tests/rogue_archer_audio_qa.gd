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
    for cls in ["rogue", "archer"]:
        var path := "res://tests/fixtures/class_qa/RogueSkillQA.tscn" if cls == "rogue" else "res://tests/fixtures/class_qa/ArcherSkillQA.tscn"
        var qa = load(path).instantiate()
        root.add_child(qa)
        current_scene = qa
        await create_timer(0.3).timeout
        var audio = qa.get_node_or_null("ClassAudio")
        if audio == null:
            check(false, cls + " audio node missing")
            qa.queue_free()
            await process_frame
            continue
        heard.clear()
        audio.cue_played.connect(func(name: String): heard.append(name))
        for cue in audio.cues:
            var stream = load(audio.cues[cue].path)
            check(stream is AudioStreamWAV and stream.get_length() > 0.0 and stream.data.size() > 100, cls + " missing cue: " + cue)
        check(qa.get_qa_status().contains("T down") and qa.get_qa_status().contains("Y revive") and qa.get_qa_status().contains("U ghost"), cls + " debug help")
        for pair in [["qa_down", KEY_T], ["qa_revive", KEY_Y], ["qa_ghost", KEY_U]]:
            var events := InputMap.action_get_events(pair[0])
            check(events.size() == 1 and events[0].physical_keycode == pair[1], cls + " debug key")
        if cls == "rogue":
            qa._release_daggers(Vector2.RIGHT)
            check(heard.count("dagger_release") == 1, "two daggers have one release cue")
            qa.body.global_position = Vector2(410, 560)
            await physics_frame
            check(qa._commit_skill(0, Vector2.RIGHT, Vector2.ZERO), "Swipe starts")
            check(heard.count("swipe") == 1, "Swipe start cue")
            qa.cancel_skill()
            qa._commit_skill(1, Vector2.ZERO, Vector2.ZERO)
            check(heard.count("powder_explosion") == 0, "Shock Powder must not sound during pickup")
            await create_timer(0.65).timeout
            check(heard.count("powder_explosion") == 1, "Tapping Shock Powder plays one cue at the delayed explosion")
            await create_timer(0.25).timeout
            qa.skill_cooldowns[1] = 0.0
            check(qa._commit_skill(1, Vector2.ZERO, Vector2.ZERO), "Shock Powder can be prepared again")
            await create_timer(0.1).timeout
            qa.cancel_skill()
            await create_timer(0.55).timeout
            check(heard.count("powder_explosion") == 1, "Interrupted Shock Powder must not play an explosion")
            qa.skill_cooldowns[1] = 0.0
            check(qa._commit_skill(1, Vector2.RIGHT, Vector2.ZERO), "Thrown Shock Powder can start")
            await create_timer(0.3).timeout
            check(heard.count("powder_explosion") == 1, "Thrown Shock Powder must not sound during pickup")
            await create_timer(1.1).timeout
            check(heard.count("powder_explosion") == 2, "Thrown Shock Powder plays once when the sack impacts")
            var enemy = qa.get_node("TestEnemy")
            qa.body.global_position = enemy.global_position + Vector2(-60, 0)
            qa.body.velocity = Vector2.ZERO
            await create_timer(0.15).timeout
            check(qa._commit_skill(2, Vector2.RIGHT, enemy.global_position + Vector2(0, -40)), "Shadowstep starts")
            check(heard.count("shadowstep") == 1, "Shadowstep cue")
            qa.body.global_position = Vector2(550, 560)
            qa.body.velocity = Vector2.ZERO
            await create_timer(0.15).timeout
            check(qa._commit_skill(3, Vector2.RIGHT, enemy.global_position + Vector2(0, -40)), "Mutilate starts")
            await create_timer(1.0).timeout
            check(heard.count("mutilate") == 1 and heard.count("mutilate_hit") == 1, "Mutilate start and confirmed hit cues")
        else:
            qa._activate_power_shot()
            check(heard.count("power") == 1, "Power Shot activation cue")
            qa.fire_archer_arrow(Vector2.RIGHT, "basic")
            check(heard.count("bow_release") == 1, "basic arrow release cue")
            qa.fire_archer_arrow(Vector2.RIGHT, "barrage")
            check(heard.count("bow_release") == 1, "Barrage must not duplicate basic release cue")
            qa._begin_aim(2)
            check(heard.count("bow_draw") == 1, "Barrage draw cue")
            qa._commit_volley(2)
            check(heard.count("barrage") == 1, "Barrage release cue")
            qa._end_skill()
            qa._begin_aim(3)
            qa._commit_volley(3)
            check(heard.count("rain") == 1, "Rain release cue")
            qa._end_skill()
            qa.archer_impact_sound(qa.body.global_position)
            check(heard.count("arrow_impact") == 1, "one arrow impact cue")
            qa.body.global_position = qa.get_node("TestEnemy").global_position + Vector2(-50, 0)
            qa.facing = 1
            Input.action_press("qa_kick")
            await create_timer(0.55).timeout
            Input.action_release("qa_kick")
            check(heard.count("kick") >= 1 and heard.count("kick_hit") >= 1, "kick and confirmed hit cues")
        qa.body.global_position = Vector2(410, 560)
        await create_timer(0.2).timeout
        check(qa.request_down(), cls + " down")
        check(heard.count("down") == 1, cls + " down sound")
        qa.mode = "downed"
        check(qa.request_revive(), cls + " revive")
        check(heard.count("revive") == 1, cls + " revive sound")
        qa.queue_free()
        await process_frame
        await create_timer(0.3).timeout
    print("ROGUE_ARCHER_AUDIO failures: ", failures)
    quit(1 if failures else 0)
