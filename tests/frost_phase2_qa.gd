extends SceneTree

func _initialize() -> void:
    run.call_deferred()

func run() -> void:
    var scene := load("res://tests/fixtures/class_qa/FrostMageSkillQA.tscn") as PackedScene
    assert(scene != null, "Frost Mage QA scene must exist")
    var qa = scene.instantiate()
    root.add_child(qa)
    current_scene = qa
    await create_timer(0.3).timeout
    assert(qa.selected == 6 and qa.body.is_on_floor())
    assert(qa.skill_icons.size() == 5 and qa.skill_assets.size() >= 29)
    qa._begin_frost(0)
    qa._release_frost(0)
    assert(qa.active_slot == -1 and not qa.winter_ready, "Early release must cancel")
    var bar = qa.get_node("SkillHUD").charge_bar
    qa._begin_frost(2)
    qa._step_skill(0.8)
    assert(is_zero_approx(bar.fill.size.x), "Ice Lance starts charging after 0.8 s of formation")
    qa._step_skill(0.4)
    assert(is_equal_approx(bar.fill.size.x, bar.track.size.x * 0.5), "Ice Lance should be half charged at 1.2 s")
    qa._step_skill(0.4)
    assert(is_equal_approx(bar.fill.size.x, bar.track.size.x), "Ice Lance should be fully charged at 1.6 s")
    qa._release_frost(2)
    var lance = qa.get_child(-1)
    assert(lance.kind == "lance" and is_equal_approx(lance.charge, 1.0))
    assert(is_equal_approx(lance.velocity.length(), qa.LANCE_MAX_SPEED))
    qa._cancel_frost()
    var enemy = qa.get_node("TestEnemy")
    for slot in [1, 2, 3]:
        qa.winter_ready = false
        qa._begin_frost(slot)
        qa.skill_time = qa.FROST_PREP
        qa._release_frost(slot)
        assert(qa.winter_ready, "A successful release from tier %d readies Winter's Chill" % slot)
        qa._cancel_frost()
    qa._frost_projectile_hit(0, "icicle", Vector2.ZERO, qa.get_node("Floor"))
    assert(qa.winter_ready, "A missed weapon projectile leaves Winter's Chill ready")
    var before: int = enemy.hits
    qa._frost_projectile_hit(0, "icicle", enemy.global_position + Vector2(0, -40), enemy)
    assert(enemy.hits == before + 1 and not qa.winter_ready, "Icicle consumes readiness on an eligible hit")
    assert(qa.frost_states[enemy.get_instance_id()].freeze == 2.0, "The charged hit freezes its target for two seconds")
    qa.queue_free()
    await process_frame
    print("Frost Mage Phase 2 QA checks passed")
    quit()
