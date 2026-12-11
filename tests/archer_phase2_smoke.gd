extends SceneTree

func _initialize() -> void:
    run.call_deferred()

func run() -> void:
    var packed := load("res://tests/fixtures/class_qa/ArcherSkillQA.tscn") as PackedScene
    if packed == null:
        push_error("Archer Phase 2 QA scene must exist")
        quit(1)
        return
    var scene := packed.instantiate()
    root.add_child(scene)
    current_scene = scene
    await create_timer(0.3).timeout
    assert(scene.selected == 2, "Archer must be the controlled character")
    assert(scene.has_method("fire_archer_arrow"), "Archer must support independent arrows")
    print("ARCHER_PHASE2_SMOKE passed")
    quit(0)
