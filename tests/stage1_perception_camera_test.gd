extends SceneTree

func _initialize() -> void:
    call_deferred("run")

func run() -> void:
    for index in range(8):
        var stage = load("res://scenes/stages/ancient_forest/Stage1QA.tscn").instantiate()
        root.add_child(stage)
        await process_frame
        assert(stage.activate_character(index))
        for point in [Vector2(960, 1280), Vector2(6144, 1500)]:
            stage.player.body.global_position = point
            stage.player.body.velocity = Vector2.ZERO
            for frame in range(5): await process_frame
            var camera: Camera2D = stage.player.get_node("Camera2D")
            preload("res://scripts/terrain_runtime.gd").update_perception_overlay(stage, stage.player.body, camera)
            var expected: Vector2 = camera.get_screen_center_position() - stage.perception_overlay.size / 2.0
            if stage.perception_overlay.global_position.distance_to(expected) > 2.0:
                printerr("Overlay differs from active camera for class ", index, ": ", stage.perception_overlay.global_position, " expected ", expected)
                stage.free()
                quit(1)
                return
            var material = stage.perception_overlay.material as ShaderMaterial
            assert((material.get_shader_parameter("area_origin") as Vector2).is_equal_approx(stage.perception_overlay.global_position))
        stage.free()
    print("STAGE1_PERCEPTION_CAMERA_OK")
    quit()
