extends SceneTree

func _initialize() -> void:
    call_deferred("run_test")

func run_test() -> void:
    var arena = load("res://scenes/qa/characters/ClassSkillQA.tscn").instantiate()
    arena.initial_class = 0
    root.add_child(arena)
    for i in range(8):
        arena.switch_class(i)
        await physics_frame
        await process_frame
        var qa: Node = arena.active
        var perception = qa.get_node_or_null("ClassPerception")
        if perception == null or perception.get_node_or_null("SharedPerceptionLighting") == null or perception.perception_ray_texture == null:
            push_error("Missing perception for class %d" % i)
            quit(1)
            return
        if qa.get_node("TerrainVisuals").collision_layer & (1 << 19) == 0:
            push_error("Terrain does not block perception for class %d" % i)
            quit(1)
            return
        var platform = qa.get_node_or_null("PlatformOne")
        if platform != null and platform.collision_layer & (1 << 19) != 0:
            push_error("One-way platform blocks perception for class %d" % i)
            quit(1)
            return
        perception.set_physics_process(false)
        var previous_facing: int = perception.perception_facing
        var p = preload("res://scripts/terrain_perception.gd")
        p.update(perception, qa.body, -previous_facing, 0.05)
        if not is_equal_approx(perception.perception_delay, 0.05) or perception.perception_expand != 0.0:
            push_error("Turn delay incorrect for class %d" % i)
            quit(1)
            return
        p.update(perception, qa.body, -previous_facing, 0.05)
        if perception.perception_delay != 0.0 or perception.perception_expand != 0.0:
            push_error("Turn delay did not end at 0.1 seconds for class %d" % i)
            quit(1)
            return
        p.update(perception, qa.body, -previous_facing, 0.05)
        if perception.perception_expand <= 0.0:
            push_error("Cone does not expand for class %d" % i)
            quit(1)
            return
        if i == 0:
            qa.transition = "skill_whirlwind"
            p.update(perception, qa.body, previous_facing, 0.0)
            perception._process(0.0)
            var material: ShaderMaterial = perception.perception_overlay.material
            assert(material.get_shader_parameter("both_directions"))
            assert(is_equal_approx(material.get_shader_parameter("cone_edge"), 0.342))
            qa.transition = ""
            p.update(perception, qa.body, previous_facing, 0.0)
            perception._process(0.0)
            assert(not material.get_shader_parameter("both_directions") and material.get_shader_parameter("forward_enabled") == 0.0)
    print("Class perception smoke test passed for eight classes")
    arena.queue_free()
    quit()
