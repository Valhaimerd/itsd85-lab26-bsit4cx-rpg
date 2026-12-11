extends SceneTree

func _initialize() -> void:
    call_deferred("run")

func run() -> void:
    for index in range(8):
        var stage = load("res://scenes/stages/ancient_forest/Stage1QA.tscn").instantiate()
        root.add_child(stage)
        await process_frame
        assert(stage.activate_character(index))
        for frame in range(5): await physics_frame
        var actor = stage.player
        assert(actor.body.is_on_floor())
        var x: float = actor.body.global_position.x
        Input.action_press("qa_right")
        for frame in range(10): await physics_frame
        Input.action_release("qa_right")
        assert(actor.body.global_position.x > x)
        var y: float = actor.body.global_position.y
        Input.action_press("qa_jump")
        for frame in range(8): await physics_frame
        Input.action_release("qa_jump")
        assert(actor.body.global_position.y < y)
        stage.free()
    print("STAGE1_PLAYER_MOVEMENT_OK")
    quit()
