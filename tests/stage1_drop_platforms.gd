extends SceneTree

func _initialize() -> void:
    call_deferred("run")

func run() -> void:
    var stage = load("res://scenes/stages/ancient_forest/Stage1QA.tscn").instantiate()
    root.add_child(stage)
    var controller = load("res://scripts/characters/shared/character_action_qa.gd").new()
    await process_frame
    var platforms := 0
    for body in stage.get_node("Terrain").get_children():
        for child in body.get_children():
            if child is CollisionShape2D and child.one_way_collision:
                platforms += 1
                if not body.is_in_group("qa_drop_platform"):
                    printerr("One-way platform missing drop group: ", body.name)
                    stage.free()
                    quit(1)
                    return
                if not controller._is_drop_platform(body):
                    printerr("Player controller does not recognize platform: ", body.name)
                    controller.free()
                    stage.free()
                    quit(1)
                    return
    if platforms == 0:
        printerr("No one-way platforms found")
        stage.free()
        quit(1)
        return
    print("Stage1 one-way platforms expose drop group: ", platforms)
    controller.free()
    stage.free()
    quit(0)
