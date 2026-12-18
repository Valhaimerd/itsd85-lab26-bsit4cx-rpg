extends SceneTree

func _initialize() -> void:
    run.call_deferred()

func run() -> void:
    var arena = load("res://tests/fixtures/set1_mobs_mechanics.tscn").instantiate()
    root.add_child(arena)
    current_scene = arena
    for layout in range(2):
        if layout == 1:
            var old_generation: int = arena.navigation_map.generation
            arena._switch_map()
            assert(not arena.navigation_map.ready and arena.navigation_map.generation != old_generation)
        while not arena.navigation_map.ready:
            await physics_frame
        for index in range(10):
            arena._select_monster(index)
            var actor = arena.monster_owner
            var navigator = actor.navigator
            assert(navigator.navigation == arena.navigation_map, "Species %d did not attach to the map" % index)
            actor.set_physics_process(false)
            actor.position = Vector2(224.0, 509.0)
            actor.velocity = Vector2.ZERO
            var destination := Vector2(352.0, 512.0)
            var walked := false
            for frame in range(160):
                await physics_frame
                actor.velocity.y += 1400.0 / 60.0
                if actor.is_on_floor():
                    actor._navigate_body(1.0 / 60.0, destination)
                    assert(absf(actor.velocity.x) <= actor.move_speed + 0.01)
                    walked = walked or actor.velocity.x > 1.0
                actor.move_and_slide()
                if walked and actor.is_on_floor() and absf(actor.position.x - destination.x) < 4.0:
                    break
            assert(walked and actor.is_on_floor() and absf(actor.position.x - destination.x) < 4.0,
                "Map %d species %d did not physically walk the generated route (%s, %s)" % [layout, index, actor.position, navigator.route_status])
        print("MONSTER_NAVIGATION_ALL_PROFILES_MAP_OK ", layout + 1)
    arena.queue_free()
    await process_frame
    quit()

