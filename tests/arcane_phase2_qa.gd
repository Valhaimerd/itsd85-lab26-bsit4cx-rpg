extends SceneTree

var failures := 0

func check(ok: bool, message: String) -> void:
    if not ok:
        failures += 1
        push_error(message)

func _initialize() -> void:
    run.call_deferred()

func run() -> void:
    if not ResourceLoader.exists("res://tests/fixtures/class_qa/ArcaneMageSkillQA.tscn"):
        check(false, "Arcane Mage must have its own Phase 2 scene")
        quit(1)
        return
    var qa = load("res://tests/fixtures/class_qa/ArcaneMageSkillQA.tscn").instantiate()
    root.add_child(qa)
    current_scene = qa
    await create_timer(0.3).timeout
    check(qa.selected == 7 and qa.skill_icons.size() == 5, "Arcane scene selects the mage and its five icons")
    var enemy = qa.get_node("TestEnemy")
    var before: int = enemy.hits
    qa._arcane_hit(enemy, 10.0)
    check(enemy.hits == before + 2 and qa.fissile_cooldown > 0.0, "First Arcane hit applies one nonrecursive passive explosion")
    before = enemy.hits
    qa._arcane_hit(enemy, 10.0)
    check(enemy.hits == before + 1, "Fissile does not retrigger during cooldown")
    qa._begin_arcane(0)
    qa._release_arcane(0)
    check(qa.active_slot == -1 and qa.skill_cooldowns[0] == 0.0, "Blast cancels an early release")
    qa.queue_free()
    await process_frame
    print("ARCANE_PHASE2_QA failures: ", failures)
    quit(1 if failures else 0)
