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
    var enemy = qa.get_node("TestEnemy")
    qa._frost_nova(qa.body.global_position)
    assert(qa.winter_ready, "Nova arms Winter's Chill")
    var before: int = enemy.hits
    qa._frost_projectile_hit("icicle", enemy.global_position + Vector2(0, -40), enemy)
    assert(enemy.hits == before + 1 and not qa.winter_ready, "Icicle consumes readiness on an eligible hit")
    assert(qa.frost_states.has(enemy.get_instance_id()), "Icicle applies Frost status")
    qa.queue_free()
    await process_frame
    print("Frost Mage Phase 2 QA checks passed")
    quit()
