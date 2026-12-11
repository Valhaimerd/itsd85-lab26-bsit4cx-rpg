extends SceneTree

func _initialize() -> void:
    run.call_deferred()

func run() -> void:
    var arena = load("res://scenes/qa/combat/GameTerrainQA.tscn").instantiate()
    arena.initial_class = 0
    root.add_child(arena)
    await process_frame
    for step in range(10): await physics_frame
    var shortcut_player = arena.active
    var shortcut_life = shortcut_player.get_node("GameTerrainLife")
    shortcut_life.set_physics_process(false)
    assert(shortcut_player.request_down(), "manual down shortcut must be accepted")
    shortcut_life._physics_process(0.0)
    assert(shortcut_player.test_health == 0.0 and shortcut_life.indicator.visible)
    assert(shortcut_life.indicator.z_index == 11 and shortcut_life.indicator.text.contains("30s"))
    arena.switch_class(1)
    for index in range(8):
        arena.switch_class(index)
        var player = arena.active
        var life = player.get_node("GameTerrainLife")
        life.set_physics_process(false)
        player.take_test_damage(10000.0)
        assert(player.test_health <= 0.0)
        life._physics_process(0.0)
        assert(player.mode == "downing", "lethal damage must down class %d" % index)
        assert(life.indicator.visible and life.indicator.text.contains("30s"))
        life._physics_process(29.9)
        assert(player.mode != "ghost" and life.indicator.visible)
        life._physics_process(0.2)
        assert(life.state == "fade" and not life.indicator.visible)
        life._physics_process(0.5)
        assert(player.mode == "ghost_fade" and player.current.modulate.a < 0.6)
        life._physics_process(0.5)
        assert(player.mode == "ghost" and player.current.animation == "ghost_float")
        var start: float = player.body.global_position.x
        Input.action_press("qa_right")
        for step in range(5): await physics_frame
        Input.action_release("qa_right")
        assert(player.body.global_position.x > start, "ghost movement class %d" % index)
    arena.switch_class(0)
    var revived = arena.active
    var revive_life = revived.get_node("GameTerrainLife")
    revive_life.set_physics_process(false)
    revived.take_test_damage(10000.0)
    revive_life._physics_process(0.0)
    revived.mode = "downed"
    assert(revived.request_revive())
    revive_life._physics_process(0.0)
    assert(revived.test_health == 100.0 and not revive_life.indicator.visible)
    revive_life._physics_process(31.0)
    assert(revived.mode == "reviving", "revival must cancel countdown")
    arena.switch_class(1)
    var viewer = arena.active
    var other = Node2D.new()
    var other_label = Label.new()
    arena.add_child(other)
    other.add_child(other_label)
    other_label.add_to_group("qa_revive_indicators")
    viewer.facing = 1
    viewer.perception_facing = 1
    viewer.perception_expand = 1.0
    viewer.perception_delay = 0.0
    other.global_position = viewer.body.global_position + Vector2(-400, 0)
    viewer._update_perception(0.1)
    assert(other_label.modulate.a == 0.0, "indicator behind viewer must be hidden")
    other.global_position = viewer.body.global_position + Vector2(50, 0)
    viewer._update_perception(0.1)
    assert(other_label.modulate.a == 1.0, "nearby indicator must be visible")
    print("Eight class downed, countdown, fade and ghost movement passed")
    arena.free()
    await process_frame
    await process_frame
    quit()
