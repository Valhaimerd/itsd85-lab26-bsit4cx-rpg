extends SceneTree

const STAGE := preload("res://scenes/stages/ancient_forest/Stage1QA.tscn")
const MONSTER := preload("res://scripts/game_terrain_monsters.gd")
const SCENARIOS := preload("res://scripts/stages/ancient_forest/stage1_scenarios.gd")
const PROJECTILE := preload("res://scripts/rogue_test_projectile.gd")
const LAN_MATCH := preload("res://scripts/multiplayer/lan_match.gd")

var failures := 0

func _initialize() -> void:
    run.call_deferred()

func run() -> void:
    for index: int in [1, 3, 4, 5, 6, 7]:
        var stage := STAGE.instantiate()
        root.add_child(stage)
        current_scene = stage
        if not stage.activate_character(index):
            quit(1)
            return
        var player: Node = stage.player
        player.set_physics_process(false)
        player.body.global_position = Vector2(1322, 1279)
        var manager := MONSTER.new()
        manager.stage_world = stage
        stage.add_child(manager)
        manager.spawn(10, player, false, Vector2(1152, 1279), false, SCENARIOS.get_rules(0))
        var boss: Node2D = manager.monster_owner
        boss.set_physics_process(false)
        manager._finish_appearance()
        boss.facing = 1
        boss._update_damage_area()
        await physics_frame
        await physics_frame
        var horn: Vector2 = boss.damage_area.get_child(0).global_position
        match index:
            1:
                await check_powder(player, boss, horn)
            5, 6:
                check_blast(player, boss, horn, index)
        if index in [1, 3, 4, 7]:
            for direction: int in [1, -1]:
                boss.facing = direction
                boss._update_damage_area()
                horn = boss.damage_area.get_child(0).global_position
                check_lock(player, boss, horn, index)
            var facing_horn: Vector2 = boss.damage_area.get_child(0).global_position
            var old_position: Vector2 = player.body.global_position
            player.body.global_position = boss.global_position + Vector2(1100, 0)
            check_lock(player, boss, facing_horn, index, false)
            player.body.global_position = old_position
            if index == 7:
                check_guest_facing(player, boss)
            boss.appearance_locked = true
            check_lock(player, boss, facing_horn, index, false)
        stage.queue_free()
        await process_frame
    print("STAGE1_LESHEN_SKILL_HURTBOXES failures: ", failures)
    quit(1 if failures > 0 else 0)

func check_powder(player: Node, boss: Node2D, horn: Vector2) -> void:
    var contacts: Array[Vector2] = []
    var sack := PROJECTILE.new()
    player.add_child(sack)
    sack.impacted.connect(func(point: Vector2): contacts.append(point))
    sack.launch(player, horn + Vector2(100, -7), Vector2.LEFT * 550.0, "sack")
    for frame in range(40):
        await physics_frame
        if not is_instance_valid(sack): break
    check(contacts.size() == 1 and contacts[0].distance_to(horn) < 25.0,
        "Shock Powder projectile must contact a horn")
    check(boss.statuses.has_status("stun"), "Shock Powder horn contact must apply stun")

func check_blast(player: Node, boss: Node2D, horn: Vector2, index: int) -> void:
    var meteor := index == 5
    var blast: Callable = player._meteor_impact if meteor else player._frost_nova
    var radius: float = player.METEOR_RADIUS if meteor else player.NOVA_RADIUS
    var effect := "Meteor" if meteor else "Frost Nova"
    var before: float = boss.health
    blast.call(horn + Vector2(100.0, 0))
    check(is_equal_approx(boss.health, before - (16.0 if meteor else 15.0)), effect + " must damage overlapping horn once")
    var after: float = boss.health
    # At this height only the narrow body is nearby. The merged bounding box reaches the horn's x.
    blast.call(boss.global_position + Vector2(radius + 64.0, -8.0))
    check(is_equal_approx(boss.health, after), effect + " must miss a gap outside the individual hurtboxes")
    if not meteor:
        check(not boss.statuses.has_status("freeze"), "Frost Nova must leave Leshen freeze-immune")

func check_lock(player: Node, boss: Node2D, point: Vector2, index: int, expected := true) -> void:
    match index:
        1:
            check((player._select_target(2, point) == boss) == expected, "Shadowstep horn eligibility")
            check((player._select_target(3, point) == boss) == expected, "Mutilate horn eligibility")
        3:
            check((player._paladin_target(point, 1) == boss) == expected, "Purge Heal horn eligibility")
        4:
            check((player._recipient_at(point) == boss) == expected, "Radiant Burst horn eligibility")
        7:
            check((player._select_target(0, point) == boss) == expected, "Arcane Blast horn eligibility")
            check((player._select_target(1, point) == boss) == expected, "Arcane Missiles horn eligibility")

func check_guest_facing(player: Node, boss: Node2D) -> void:
    var game := LAN_MATCH.new()
    game.mobs[1] = boss
    var sprite: AnimatedSprite2D = boss.sprite
    var right_horn := boss.to_global(Vector2(47, -221))
    game._apply_monster([1, boss.global_position, sprite.animation, sprite.frame, sprite.frame_progress, false,
        Color.WHITE, Color.WHITE, true, false, boss.health, 0.0, sprite.position, sprite.scale])
    check(boss.damage_area.get_child(0).global_position.is_equal_approx(right_horn),
        "Guest boss snapshot must mirror the aiming hurtboxes with the sprite")
    check_lock(player, boss, right_horn, 7)
    game.free()

func check(ok: bool, message: String) -> void:
    if not ok:
        failures += 1
        push_error(message)
