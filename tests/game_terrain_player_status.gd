extends SceneTree
func _initialize(): run.call_deferred()
func run():
    var arena = load("res://scenes/qa/combat/GameTerrainQA.tscn").instantiate()
    arena.initial_class = 0
    root.add_child(arena)
    await process_frame
    for index in range(8):
        arena.switch_class(index)
        var player = arena.active
        for step in range(4): await physics_frame
        var slow = player.get_node("MonsterQASlow")
        var baseline: float = player._get_move_speed()
        slow.apply_slow("spider_web", 0.5, 2.0)
        assert(is_equal_approx(player._get_move_speed(), baseline * 0.5), "slow class %d" % index)
        assert(is_instance_valid(slow.visual))
        var rooted = player.get_node("MossRoot")
        rooted.apply_root(2.0)
        assert(rooted.remaining > 0 and is_instance_valid(rooted.root_visual))
        var stun = player.get_node("MonsterQAStun")
        stun.apply_stun(1.0)
        assert(stun.remaining > 0 and is_instance_valid(stun.halo))
        stun.clear_stun()
        rooted.clear_root()
    print("All eight classes status effects attached")
    arena.free()
    quit()
