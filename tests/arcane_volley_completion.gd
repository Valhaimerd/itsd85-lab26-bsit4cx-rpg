extends SceneTree

var failures := 0

func check(ok: bool, message: String) -> void:
    if not ok:
        failures += 1
        push_error(message)

func _initialize() -> void:
    run.call_deferred()

func run() -> void:
    var qa = load("res://tests/fixtures/class_qa/ArcaneMageSkillQA.tscn").instantiate()
    root.add_child(qa)
    current_scene = qa
    await create_timer(0.3).timeout
    var enemy = qa.get_node("TestEnemy")
    qa._begin_arcane(1)
    qa.arcane_target = enemy
    await create_timer(1.0).timeout
    check(qa.arcane_missiles_launched == 0 and qa.transition == "rogue_arcane_hold", "Preparation and holding cannot launch missiles")
    qa._release_arcane(1)
    await create_timer(3.7).timeout
    check(qa.arcane_missiles_launched == 12, "The timed volley must launch twelve missiles")
    check(enemy.hits >= 12, "Launched missiles must home to and hit the selected enemy")
    check(qa.transition != "rogue_arcane_volley", "The completed volley must recover")
    qa.queue_free()
    await process_frame
    print("ARCANE_VOLLEY_COMPLETION failures: ", failures)
    quit(1 if failures else 0)
