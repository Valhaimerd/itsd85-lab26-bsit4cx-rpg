extends SceneTree

const MOBS := preload("res://scenes/qa/monsters/mobs/set1/set1mobs.tscn")
const BOSS := preload("res://scenes/qa/monsters/boss/set1/set1boss.tscn")

var failures := 0

func _initialize() -> void:
    run.call_deferred()

func run() -> void:
    await check_mobs()
    if failures == 0:
        check_boss()
        await process_frame
    if failures == 0:
        print("SET1_MONSTER_STAGE_PARITY_OK")
    quit(0 if failures == 0 else 1)

func check_mobs() -> void:
    var arena := MOBS.instantiate()
    root.add_child(arena)
    var manager = arena.monster_manager
    var actor = arena.monster_owner
    var hurtbox := actor.get_node("WolfHurtbox") as Area2D
    check(manager.appearance_active and actor.appearance_locked and hurtbox.collision_layer == 0,
        "Set 1 must start with the Stage 1 materialization and damage gate")
    check(not actor.receive_test_hit(10), "A materializing mob must reject damage")
    for _frame in range(160):
        if not manager.appearance_active:
            break
        await physics_frame
    check(not manager.appearance_active and not actor.appearance_locked and hurtbox.collision_layer == 4,
        "Materialization must end with the normal combat hurtbox")
    check(actor.is_physics_processing(), "The mob's AI must start when materialization finishes")
    check_pursuit(arena, actor)

    # Force the existing random drop branch to verify its lifecycle deterministically.
    manager.health_orb_drop_chance = 1.0
    actor.receive_test_hit(actor.health)
    await process_frame
    var orb := arena.get_node_or_null("HealthOrb")
    check(is_instance_valid(orb), "A mob can drop the Stage 1 health pickup")
    actor.sprite.speed_scale = 100.0
    for _frame in range(20):
        if manager.corpse_tween != null:
            break
        await physics_frame
    var tween: Tween = manager.corpse_tween
    if check(tween != null, "The shared mob lifecycle must schedule the corpse hold and fade"):
        tween.pause()
        tween.custom_step(maxf(0.0, 7.9 - tween.get_total_elapsed_time()))
        check(actor.sprite.self_modulate.a > 0.99, "The corpse must hold before fading")
        tween.custom_step(0.6)
        var opacity: float = actor.sprite.self_modulate.a
        check(opacity > 0.3 and opacity < 0.6, "The corpse must fade after its eight-second hold")
        tween.custom_step(0.6)
        check(actor.is_queued_for_deletion(), "A faded corpse must be removed")
        await process_frame
    arena._switch_map()
    check(arena.active_map == 1 and arena.map_layout.name == &"Set1Map2", "Mobs must load the renamed second map")
    check(not is_instance_valid(orb) or orb.is_queued_for_deletion(), "Map changes must clear pickups from the old fight")
    check(arena.pursuit.points.is_empty() and arena.pursuit.seconds_left == 30.0, "Map changes must reset pursuit")
    arena.free()

func check_boss() -> void:
    var arena := BOSS.instantiate()
    root.add_child(arena)
    arena._physics_process(30.0)
    check(not arena.pursuit.active and arena.pursuit.points.is_empty(), "Manual boss control must not sample AI pursuit")
    arena._set_ai(true)
    check_pursuit(arena, arena.boss_ai)
    arena._switch_map()
    check(arena.active_map == 1 and arena.map_layout.name == &"Set1Map2", "Leshen must load the renamed second map")
    check(arena.pursuit.points.is_empty() and arena.pursuit.seconds_left == 30.0, "The boss map change must reset pursuit")
    arena._physics_process(30.0)
    check(arena.boss_ai.pursuit_points == [arena.player.body.global_position], "The replacement boss AI must use the new fight's sampled destination")
    arena._set_ai(false)
    check(arena.boss_ai.pursuit_points.is_empty(), "Switching to manual control must clear the AI pursuit points")
    arena.free()

func check_pursuit(arena, controller) -> void:
    arena.pursuit.reset()
    var original_position: Vector2 = arena.player.body.global_position
    arena._physics_process(29.75)
    check(not arena.pursuit.active and controller.pursuit_points.is_empty(), "Pursuit must wait for 30 active seconds")
    arena._physics_process(0.25)
    check(arena.pursuit.active and controller.pursuit_points == [original_position], "The controller must get the first sampled position")
    arena.player.body.global_position += Vector2(64, 0)
    arena._physics_process(9.75)
    check(controller.pursuit_points == [original_position], "A pursuit point must stay frozen until the refresh")
    arena._physics_process(0.25)
    check(controller.pursuit_points == [arena.player.body.global_position], "The controller must get the new sample after 10 seconds")
    arena.player.mode = "downed"
    arena._physics_process(0.1)
    check(controller.pursuit_points.is_empty(), "The pursuit sample must drop an ineligible actor between refreshes")
    arena.player.mode = "alive"

func check(condition: bool, message: String) -> bool:
    if not condition:
        failures += 1
        push_error(message)
    return condition
