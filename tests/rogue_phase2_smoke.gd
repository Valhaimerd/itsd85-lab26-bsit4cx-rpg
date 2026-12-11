extends SceneTree

func _initialize() -> void:
    run.call_deferred()

func run() -> void:
    if not ResourceLoader.exists("res://tests/fixtures/class_qa/RogueSkillQA.tscn"):
        push_error("Rogue Phase 2 scene is missing")
        quit(1)
        return
    var scene = load("res://tests/fixtures/class_qa/RogueSkillQA.tscn").instantiate()
    root.add_child(scene)
    current_scene = scene
    await create_timer(0.3).timeout
    if scene.selected != 1 or scene.current == null or not scene.current.visible:
        push_error("Rogue must be the controlled character")
        quit(1)
        return
    if scene.skill_icons.size() != 5 or not scene.get_node("TestEnemy").alive:
        push_error("Rogue skills and test dummy must be available")
        quit(1)
        return
    print("ROGUE_PHASE2_SMOKE scene, character, icons and dummy passed")
    quit(0)
