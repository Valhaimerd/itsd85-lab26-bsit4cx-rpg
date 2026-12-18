extends SceneTree
func _initialize() -> void:
    run.call_deferred()
func run() -> void:
    var arena = load("res://tests/fixtures/set1_mobs_mechanics.tscn").instantiate()
    root.add_child(arena)
    current_scene = arena
    await process_frame
    for i in range(10):
        arena._select_monster(i)
        if arena.monster.texture_filter != CanvasItem.TEXTURE_FILTER_NEAREST:
            push_error("Monster %d filtering incorrect" % i)
            quit(1)
            return
    print("All ten arena monsters use nearest filtering")
    arena.queue_free()
    await process_frame
    quit(0)
