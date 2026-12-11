extends SceneTree

func _initialize() -> void:
    run.call_deferred()

func check(ok: bool, message: String) -> bool:
    if not ok:
        push_error(message)
        quit(1)
    return ok

func run() -> void:
    var entry = load("res://scenes/stages/ancient_forest/Stage1Entry.tscn").instantiate()
    root.add_child(entry)
    await process_frame
    if not check(await preload("res://tests/fixtures/stage1_loading.gd").prepare(entry), "Stage did not finish loading"): return
    var stage = entry.stage
    var encounter = entry.encounter
    encounter.set_physics_process(false)
    var hints = encounter.get_node("EnemyHints")
    hints.set_process(false)
    if not check(not hints.visible, "Hints should be hidden on opening"): return
    encounter.state = encounter.State.ACTIVE
    var origin := Vector2(4160, 1278)
    stage.player.body.global_position = origin
    var left = monster(stage, encounter, origin + Vector2(-900, 160))
    var right = monster(stage, encounter, origin + Vector2(1400, 0))
    encounter.pending.resize(8)
    hints._process(0.2)
    if not check(not hints.visible, "Hints shown at 10 remaining"): return
    encounter.pending.resize(7)
    left.appearance_locked = true
    hints._process(0.2)
    if not check(hints.reveal == Vector2(0, 1), "Appearing enemies should be excluded"): return
    left.appearance_locked = false
    hints._process(0.2)
    if not check(hints.reveal == Vector2.ONE and hints.strength.x > hints.strength.y, "Both sides and distance opacity are wrong"): return
    if "capture" in OS.get_cmdline_user_args():
        stage.player._update_camera()
        await RenderingServer.frame_post_draw
        var center: Vector2i = Vector2i(root.get_canvas_transform() * hints.global_position)
        var area := Rect2i(center - Vector2i(105, 65), Vector2i(210, 130))
        root.get_texture().get_image().get_region(area).save_png(OS.get_environment("TEMP").path_join("stage1_enemy_hints.png"))
    left.global_position = origin + Vector2(-768, 0)
    right.global_position = origin + Vector2(610, 410)
    hints._process(0.1)
    if not check(hints.reveal == Vector2(0.5, 0.5), "The six-tile boundary must fade arrows over 0.2 seconds"): return
    hints._process(0.1)
    if not check(not hints.visible, "Close monsters should hide hints"): return
    right.global_position = origin + Vector2(610, 480)
    hints._process(0.2)
    if not check(hints.reveal == Vector2(0, 1), "A diagonal move outside the radius should restore the hint"): return
    encounter.pending.resize(6)
    var further = monster(stage, encounter, origin + Vector2(1800, 0))
    var nearest_strength: float = hints.strength.y
    hints._process(0.2)
    if not check(is_equal_approx(hints.strength.y, nearest_strength), "Same-side arrows should use the nearest eligible monster"): return
    right.global_position = origin + Vector2(710, 0)
    hints._process(0.2)
    if not check(hints.reveal.y == 1.0 and hints.strength.y < nearest_strength and further.alive, "A farther monster should keep the same-side arrow active"): return
    encounter.cinematic.active = true
    hints._process(0.01)
    if not check(not hints.visible, "Cinematics should hide hints immediately"): return
    encounter.cinematic.active = false
    encounter.state = encounter.State.FINISHED
    hints._process(0.01)
    if not check(not hints.visible, "Results should hide hints"): return
    entry.free()
    print("STAGE1_ENEMY_HINTS_OK")
    quit()

func monster(stage: Node2D, encounter: Node2D, location: Vector2) -> Node2D:
    var manager := preload("res://scripts/game_terrain_monsters.gd").new()
    manager.stage_world = stage
    stage.add_child(manager)
    manager.spawn(0, stage.player, false, location)
    manager._finish_appearance()
    var actor: Node2D = manager.monster_owner
    encounter.undefeated[actor.get_instance_id()] = actor
    return actor
