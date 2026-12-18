extends SceneTree
func _initialize() -> void: run.call_deferred()
func run() -> void:
    var a = load("res://scenes/qa/monsters/boss/set1/set1boss.tscn").instantiate()
    root.add_child(a)
    current_scene = a
    a._set_ai(true)
    a.leshen.global_position = Vector2(800, 512)
    a.player.body.global_position = Vector2(850, 640)
    a.boss_ai.thorn_cd = 99.0
    a.boss_ai.claw_cd = 99.0
    a.boss_ai.scream_timer = 99.0
    var shot = preload("res://scripts/monsters/bosses/leshen/leshen_arena_projectile.gd").new()
    shot.direction = Vector2.DOWN
    shot.position = Vector2(800, 470)
    a.add_child(shot)
    for i in range(8): await physics_frame
    if not is_instance_valid(shot) or shot.global_position.y <= 512.0:
        push_error("Thorn did not pass the one-way platform")
        quit(1)
        return
    shot.free()
    var solid_shot = preload("res://scripts/monsters/bosses/leshen/leshen_arena_projectile.gd").new()
    solid_shot.direction = Vector2.DOWN
    solid_shot.position = Vector2(800, 600)
    a.add_child(solid_shot)
    for i in range(10): await physics_frame
    if is_instance_valid(solid_shot):
        push_error("Thorn passed solid ground")
        quit(1)
        return
    var max_y := 512.0
    for i in range(150):
        await physics_frame
        max_y = maxf(max_y, a.leshen.global_position.y)
    if max_y < 620.0:
        push_error("Boss did not descend through one-way platform: %s" % max_y)
        quit(1)
        return
    print("Leshen safe platform drop passed: ", max_y)
    a.queue_free()
    await create_timer(0.2).timeout
    quit(0)
