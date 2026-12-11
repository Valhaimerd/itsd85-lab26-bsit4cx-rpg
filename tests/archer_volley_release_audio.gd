extends SceneTree

var failures := 0
var cues: Array[String] = []

func check(ok: bool, message: String) -> void:
    if not ok:
        failures += 1
        push_error(message)

func _initialize() -> void:
    run.call_deferred()

func run() -> void:
    var qa = load("res://tests/fixtures/class_qa/ArcherSkillQA.tscn").instantiate()
    root.add_child(qa)
    current_scene = qa
    await create_timer(0.3).timeout
    qa.class_audio.cue_played.connect(func(cue: String): cues.append(cue))
    for slot in [2, 3]:
        cues.clear()
        qa._begin_aim(slot)
        qa._commit_volley(slot)
        await create_timer(1.5).timeout
        check(qa.shot_count == 3, "Volley should fire three shots")
        check(cues.count("bow_release") == 3, "Each committed volley shot must play one bow release")
        check(cues.count("barrage" if slot == 2 else "rain") == 1, "Original skill cue should play once")
        qa._end_skill()
    cues.clear()
    qa._begin_aim(2)
    qa._commit_volley(2)
    await create_timer(0.1).timeout
    qa.cancel_skill()
    await create_timer(0.7).timeout
    check(cues.count("bow_release") == 1, "Interrupting after the first shot must not play later releases")
    qa.queue_free()
    await process_frame
    await create_timer(0.3).timeout
    print("ARCHER_VOLLEY_RELEASE_AUDIO failures: ", failures)
    quit(1 if failures else 0)
