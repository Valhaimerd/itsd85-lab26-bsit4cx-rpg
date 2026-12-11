extends SceneTree
func _initialize(): run.call_deferred()
func run():
    var arena = load("res://scenes/qa/combat/GameTerrainQA.tscn").instantiate()
    arena.initial_class = 0
    root.add_child(arena)
    await process_frame
    for i in range(8):
        arena.switch_class(i)
        var player = arena.active
        await process_frame
        for obsolete in ["TestAlly", "TestEnemy", "TestEnemy2", "Floor", "Elevation", "PlatformOne", "PlatformTwo", "PlatformThree"]:
            assert(not player.has_node(obsolete), "%s remains for class %d" % [obsolete, i])
        assert(player.has_node("SoftPlatform") and player.has_node("TerrainVisuals"))
        assert(not player.can_revive_ally(), "missing ally must not be revivable")
        var hud = player.get_node_or_null("SkillHUD")
        if hud and is_instance_valid(hud.party_status):
            assert(not hud.party_status.party_rows[1].row.visible, "test ally HUD remains")
        player._set_crouch_shape(false)
        assert(player.collision.shape.size == Vector2(40,90))
        assert(player.collision.position.y == -45)
        player._set_crouch_shape(true)
        assert(player.collision.shape.size == Vector2(40,45))
        assert(player.collision.position.y == -22.5)
        assert(is_equal_approx(player.CROUCH_ANIMATION_SPEED, 2.25))
    print("Eight classes collision dimensions and animation multiplier passed")
    arena.free()
    quit()
