extends SceneTree

func _initialize() -> void:
    run.call_deferred()

func run() -> void:
    var scene = load("res://scenes/qa/characters/ClassTerrainQA.tscn").instantiate()
    scene.initial_class = 0
    root.add_child(scene)
    await process_frame
    scene.switch_class(2)
    await process_frame
    var qa = scene.active
    var hud = qa.get_node("SkillHUD")
    qa.prepared_arrows = 3
    qa.power_remaining = 5.0
    hud._process(0.0)
    assert(hud.active_status_effects.any(func(e): return e.id == "power_shot" and e.stacks == 3))
    qa.prepared_arrows = 0
    hud._process(0.0)
    assert(not hud.active_status_effects.any(func(e): return e.id == "power_shot"))
    scene.switch_class(4)
    await process_frame
    qa = scene.active
    hud = qa.get_node("SkillHUD")
    qa.grant_absorption(qa.body, 30.0)
    hud._process(0.0)
    assert(hud.active_status_effects.any(func(e): return e.id == "penance_absorption"))
    assert(hud.party_status.party_rows[0].shield.visible)
    qa._state(qa.body).shield = 0.0
    hud._process(0.0)
    assert(not hud.active_status_effects.any(func(e): return e.id == "penance_absorption"))
    assert(not hud.party_status.party_rows[0].shield.visible)
    scene.switch_class(3)
    await process_frame
    qa = scene.active
    hud = qa.get_node("SkillHUD")
    qa.self_oath_remaining = 5.0
    qa.guard_active = true
    hud._process(0.0)
    assert(hud.active_status_effects.any(func(e): return e.id == "divine_oath"))
    assert(hud.active_status_effects.any(func(e): return e.id == "guard"))
    qa.self_oath_remaining = 0.0
    qa.guard_active = false
    hud._process(0.0)
    assert(hud.active_status_effects.is_empty())
    print("CLASS_TERRAIN_STATUS_EFFECTS_OK")
    scene.queue_free()
    await process_frame
    quit(0)
