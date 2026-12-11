extends SceneTree
func _initialize() -> void: run.call_deferred()
func run() -> void:
    for map in [0, 1]:
        for offset in [-50.0, 50.0]:
            var a = load("res://scenes/qa/monsters/LeshenControlArena.tscn").instantiate()
            root.add_child(a)
            if map == 1:
                a._switch_map()
                # Make the map's wider pit one tile wide for the same clearance case.
                a._block(Vector2(1600, 576), Vector2(128, 128))
            var left: float = 1152.0 if map == 0 else 1408.0
            var center := left + 64.0
            a.leshen.global_position = Vector2(center + offset, 512)
            a.leshen.facing = -1 if offset > 0 else 1
            a.player.body.global_position = Vector2(left + 21, 640)
            for i in range(4): await physics_frame
            a._set_ai(true)
            a.boss_ai.encountered = true
            a.boss_ai.memory = 10.0
            a.boss_ai.last_seen = a.player.body.global_position
            a.boss_ai.claw_cd = 99.0; a.boss_ai.thorn_cd = 99.0; a.boss_ai.scream_timer = 99.0
            var max_y := 512.0
            var attempted := false
            for i in range(240):
                await physics_frame
                if is_instance_valid(a.boss_ai.drop_platform) and not attempted:
                    attempted = true
                    var x: float = a.leshen.global_position.x
                    if x < left + 42 or x > left + 128 - 42:
                        push_error("Map %d: drop started with body overlapping wall at %s" % [map, x]); quit(1); return
                max_y = maxf(max_y, a.leshen.global_position.y)
            if not attempted or max_y < 620.0:
                push_error("Map %d: narrow pit descent failed from offset %s" % [map, offset]); quit(1); return
            if is_instance_valid(a.boss_ai.drop_platform):
                push_error("Platform exception remained active after landing"); quit(1); return
            a.player.body.global_position = Vector2(left - 70, 512)
            a.boss_ai.last_seen = a.player.body.global_position
            a.boss_ai.memory = 10.0
            var reached_upper := false
            for i in range(300):
                await physics_frame
                if a.leshen.global_position.y < 530 and a.leshen.is_on_floor():
                    reached_upper = true
                    break
            if not reached_upper:
                push_error("Map %d: Leshen could not leave the narrow pit: %s" % [map, a.leshen.global_position]); quit(1); return
            a.free()
            await physics_frame
    print("Leshen cleared, entered and exited narrow pits from both edges on both maps")
    quit()
