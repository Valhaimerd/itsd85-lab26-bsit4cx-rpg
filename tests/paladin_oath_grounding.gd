extends SceneTree

func _initialize() -> void:
    run.call_deferred()

func run() -> void:
    var arena = load("res://scenes/qa/characters/ClassTerrainQA.tscn").instantiate()
    arena.initial_class = 0
    root.add_child(arena)
    await process_frame
    arena.switch_class(3)
    var qa = arena.active
    await create_timer(0.2).timeout
    qa._drop_hammer(qa.body)
    var hammer := find_effect(qa, &"oath_hammer")
    assert(hammer != null)
    assert(hammer.z_as_relative == false and hammer.z_index > 1)
    assert(hammer.global_position.y < qa.body.global_position.y - 400.0)
    var overhead := StaticBody2D.new()
    overhead.collision_layer = 1
    var overhead_shape := CollisionShape2D.new()
    var box := RectangleShape2D.new()
    box.size = Vector2(200, 20)
    overhead_shape.shape = box
    overhead.add_child(overhead_shape)
    qa.add_child(overhead)
    overhead.global_position = qa.body.global_position + Vector2(0, -250)
    await create_timer(0.42, true, true).timeout
    var impact := find_effect(qa, &"oath_impact")
    assert(impact != null and qa.self_oath_remaining > 0.0)
    assert(absf(impact.global_position.y + 25.0 * impact.scale.y - qa.body.global_position.y) < 1.0)
    impact.queue_free()
    overhead.queue_free()
    qa.body.global_position = Vector2(700, 560)
    qa.body.velocity = Vector2.ZERO
    await create_timer(0.2).timeout
    qa._drop_hammer(qa.body)
    await create_timer(0.42, true, true).timeout
    impact = find_effect(qa, &"oath_impact")
    assert(impact != null)
    assert(absf(impact.global_position.y + 25.0 * impact.scale.y - qa.body.global_position.y) < 1.0)
    assert(qa.body.global_position.y > 500.0)
    arena.queue_free()
    await process_frame
    await check_airborne_ally()
    print("PALADIN_OATH_GROUNDING_OK")
    quit()

func check_airborne_ally() -> void:
    var arena = load("res://scenes/qa/characters/ClassSkillQA.tscn").instantiate()
    arena.initial_class = 3
    root.add_child(arena)
    var qa = arena.active
    qa.body.global_position = Vector2(2224, 432)
    qa.body.velocity = Vector2.ZERO
    var recipient: Node2D = qa.living_allies[0]
    recipient.global_position = Vector2(2640, 462)
    var contact := Vector2(2640, 560)
    var origin := recipient.global_position + Vector2(0, -40)
    # Only the character-centered radius reaches the high dummy. A radius at
    # the recipient's feet would instead include the target on the platform.
    var high_enemy = qa.get_node("UpperPlatformEnemy")
    high_enemy.global_position = recipient.global_position + Vector2(0, -140)
    var platform_enemy = qa.get_node("LowerPlatformEnemy")
    platform_enemy.global_position = contact
    var high_hp: float = high_enemy.health
    var platform_hp: float = platform_enemy.health
    await create_timer(0.2).timeout

    var hud = qa.get_node("SkillHUD")
    var start: Vector2 = hud.right_controls.position + hud.buttons.skill2.frame.get_rect().get_center()
    hud.begin_pointer(42, start)
    await create_timer(0.5).timeout
    assert(qa.transition == "rogue_mace_hold", "Oath input must reach its aim-and-hold phase")
    var reach: Vector2 = origin - (qa.body.global_position + Vector2(0, -40))
    var radius: float = hud._wheel_radius(start)
    var dead_zone := minf(12.0, radius * 0.2)
    var drag: Vector2 = start + reach.normalized() * (dead_zone + (radius - dead_zone) * reach.length() / qa.target_range_for_skill(2))
    hud.move_pointer(42, drag)
    await physics_frame
    await physics_frame
    assert(qa.highlighted_target == recipient, "The dragged Oath aim must select the hovering ally")
    assert(qa.area_preview.visible and qa.area_preview.global_position.is_equal_approx(origin),
        "The preview radius must be centered on the selected ally rather than their feet")
    hud.end_pointer(42, drag)

    var lowest_hammer_edge := -INF
    var impact: AnimatedSprite2D
    for frame in range(60):
        await physics_frame
        var hammer := find_effect(qa, &"oath_hammer")
        if hammer != null and not hammer.is_queued_for_deletion():
            assert(is_equal_approx(hammer.global_position.x, contact.x))
            lowest_hammer_edge = maxf(lowest_hammer_edge, hammer.global_position.y + 22.0 * hammer.scale.y)
        impact = find_effect(qa, &"oath_impact")
        if impact != null:
            break
    assert(lowest_hammer_edge > contact.y - 35.0 and lowest_hammer_edge <= contact.y + 1.0,
        "The descending hammer must approach the one-way platform under the airborne recipient")
    assert(impact != null)
    assert((impact.global_position + Vector2(0, 25.0 * impact.scale.y)).distance_to(contact) < 1.0,
        "The impact artwork's lower edge must touch the one-way platform, above the pit floor")
    var explosion_origin: Vector2 = impact.global_position + impact.get_meta("terrain_light_offset", Vector2.ZERO)
    assert(explosion_origin.is_equal_approx(origin), "The explosion light must originate on the recipient")
    await physics_frame
    await physics_frame
    var lights := get_nodes_in_group("terrain_impact_lights").filter(func(light): return light.source.get_ref() == impact)
    assert(lights.size() == 1 and lights[0].global_position.is_equal_approx(origin),
        "The rendered burst light must follow the character-centered origin")
    assert(high_enemy.hits == 1 and is_equal_approx(high_enemy.health, high_hp - 14.0),
        "The enemy inside the character-centered blast radius must take exactly one hit")
    assert(platform_enemy.hits == 0 and platform_enemy.health == platform_hp,
        "The platform impact must not apply a second burst or use a feet-centered radius")
    assert(recipient.oath_left > 0.0 and qa.self_oath_remaining == 0.0 and qa.living_allies[1].oath_left == 0.0,
        "Only the selected ally must receive Divine Oath")
    arena.queue_free()
    await process_frame

func find_effect(qa: Node, animation: StringName) -> AnimatedSprite2D:
    for child in qa.get_children():
        if child is AnimatedSprite2D and child.animation == animation:
            return child
    return null
