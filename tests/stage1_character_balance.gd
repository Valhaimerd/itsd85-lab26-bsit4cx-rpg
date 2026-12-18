extends SceneTree

class Target extends Area2D:
    var health := 200.0
    var alive := true
    var stun := 0.0
    var facing := -1
    var frozen := false

    func _ready() -> void:
        add_to_group("rogue_test_enemies")

    func receive_test_hit(damage: float, _slow := false) -> bool:
        if not alive:
            return false
        health -= damage
        alive = health > 0.0
        return true

    func receive_ongoing_test_damage(damage: float) -> void:
        receive_test_hit(damage)

    func apply_root(_duration: float) -> void:
        pass

    func apply_stun(duration: float) -> void:
        stun = duration

    func apply_freeze(_duration: float) -> void:
        frozen = true

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var expected_health := [120.0, 90.0, 100.0, 130.0, 100.0, 100.0, 100.0, 100.0]
    var expected_armor := [2, 1, 0, 2, 0, 0, 0, 0]
    for index in range(expected_health.size()):
        var stage = load("res://scenes/stages/Stage1/Stage1QA.tscn").instantiate()
        root.add_child(stage)
        assert(stage.activate_character(index), "Class activation failed")
        for frame in range(8):
            await physics_frame
        var actor = stage.player
        assert(is_equal_approx(actor.test_health, expected_health[index]), "Incorrect opening HP for class %d" % index)
        assert(is_equal_approx(actor.max_health, expected_health[index]), "Incorrect HP cap for class %d" % index)
        _check_armor(actor, expected_armor[index])
        if index != 2:
            assert(is_equal_approx(actor.current.sprite_frames.get_animation_speed("attack"), 12.0))
        var target := Target.new()
        stage.add_child(target)
        target.global_position = actor.body.global_position + Vector2(65, 0)
        match index:
            0: await _warrior(actor, target)
            1: _rogue(actor, target)
            2: await _archer(actor, target)
            3: await _paladin(actor, target)
            4: await _priest(actor, target)
            5: _fire(actor, target)
            6: _frost(actor, target)
            7: await _arcane(actor, target)
        stage.queue_free()
        await process_frame
    print("STAGE1_CHARACTER_BALANCE_OK")
    quit()

func _check_armor(actor, armor: int) -> void:
    var opening_health: float = actor.test_health
    actor.test_health -= 10.0
    var injured_health: float = actor.test_health
    actor.receive_stage_damage(maxf(0.0, armor - 0.5))
    actor.receive_stage_damage(float(armor))
    assert(is_equal_approx(actor.test_health, injured_health), "Hits at or below Armor neither hurt nor heal")
    actor.receive_stage_damage(5.5)
    actor.receive_stage_damage(5.5, true)
    var after_hits := injured_health - 2.0 * (5.5 - armor)
    assert(is_equal_approx(actor.test_health, after_hits), "Armor subtracts a flat amount from each hit")
    var poison: Node = actor.get_node("MonsterQAPoison")
    poison.apply_poison()
    poison.apply_poison()
    poison._physics_process(1.0)
    assert(is_equal_approx(actor.test_health, after_hits - 2.0), "Each poison stack bypasses Armor")
    poison.stacks.clear()
    actor.test_health = opening_health

func _warrior(actor, target: Target) -> void:
    actor.test_health = 100.0
    var second := Target.new()
    actor.get_parent().add_child(second)
    second.global_position = target.global_position
    actor._deliver_basic_hit()
    assert(is_equal_approx(target.health, 186.0) and is_equal_approx(second.health, 186.0))
    assert(is_equal_approx(actor.test_health, 101.0), "One swing heals once despite hitting two targets")
    assert(actor.passive_stacks == 1)
    second.free()
    actor.projectile_hit(target, 0.0)
    assert(is_equal_approx(target.health, 178.0), "Minimum throw charge deals 8 damage")
    assert(is_equal_approx(actor.test_health, 101.0), "A hit inside the healing gate cannot heal again")
    actor._update_timers(0.101)
    actor.projectile_hit(target, 1.0)
    assert(is_equal_approx(target.health, 162.0), "Maximum throw charge deals 16 damage")
    assert(is_equal_approx(actor.test_health, 102.0) and actor.passive_stacks == 1)
    actor._begin_skill(3)
    assert(is_equal_approx(actor.preparation_total, 2.0), "Berserker wind-up is two seconds")
    actor.cancel_skill()
    assert(is_zero_approx(actor.berserk_left))
    actor._begin_skill(3)
    await create_timer(1.9).timeout
    assert(is_zero_approx(actor.berserk_left), "Berserker remains in wind-up at 1.9 seconds")
    await create_timer(0.22).timeout
    assert(actor.berserk_left > 9.7, "Berserker completes around two seconds")
    assert(is_zero_approx(actor.skill_cooldowns[3]) and not actor._skill_eligible(3))
    var buff_health: float = actor.test_health
    actor.receive_stage_damage(10.0)
    assert(is_equal_approx(actor.test_health, buff_health - 11.0), "Berserker amplifies hits before Armor")
    actor.test_health = buff_health
    actor.projectile_hit(target, 0.0)
    assert(is_equal_approx(actor.test_health, 104.0), "Berserker adds 1 HP to the normal 1 HP heal")
    actor._update_timers(0.101)
    actor.test_health = actor.max_health - 1.0
    actor.projectile_hit(target, 0.0)
    assert(is_equal_approx(actor.test_health, actor.max_health))
    actor._update_timers(actor.berserk_left)
    assert(is_equal_approx(actor.skill_cooldowns[3], 16.0))
    actor.test_health = 102.0
    actor.passive_stacks = 0
    actor._update_timers(0.101)
    target.alive = false
    actor.projectile_hit(target, 1.0)
    assert(is_equal_approx(actor.test_health, 102.0), "A rejected hit grants no healing")
    target.alive = true
    var original_position := target.global_position
    target.global_position.x += 1000.0
    actor._deliver_basic_hit()
    assert(is_equal_approx(actor.test_health, 102.0), "A missed swing grants no healing")
    target.global_position = original_position
    for charge in [0.0, 1.0]:
        var axe = preload("res://scripts/warrior_test_projectile.gd").new()
        actor.add_child(axe)
        axe.launch(actor, Vector2(-3000, -3000), Vector2(400, 0), charge)
        _check_travel_cap(axe, lerpf(300.0, 600.0, charge))
    actor._begin_skill(0)
    assert(is_equal_approx(actor.whirlwind_left, 5.25))
    assert(is_zero_approx(actor.skill_cooldowns[0]))
    actor.take_test_damage(10.0)
    assert(is_equal_approx(actor.test_health, 95.0), "Armor applies after Whirlwind reduces the hit")
    var before_spin := target.health
    actor._handle_skills(0.001)
    assert(is_equal_approx(target.health, before_spin - 5.0), "Whirlwind deals 5 base damage per tick")
    await physics_frame
    await physics_frame
    assert(actor.transition == "skill_whirlwind", "Releasing the skill control must not stop Whirlwind")
    var stage := actor.get_parent() as Node2D
    assert(stage.get_meta("perception_both_directions", false))
    var viewer: Vector2 = actor.body.global_position + Vector2(0, -40)
    var collider := StaticBody2D.new()
    collider.collision_layer = 1 << 19
    collider.position = viewer + Vector2(-70, 0)
    var shape := CollisionShape2D.new()
    var rect := RectangleShape2D.new()
    rect.size = Vector2(16, 60)
    shape.shape = rect
    collider.add_child(shape)
    var perception = preload("res://scripts/terrain_perception.gd")
    assert(perception.sees(stage, viewer, viewer + Vector2(-120, 0)))
    stage.add_child(collider)
    await physics_frame
    await physics_frame
    assert(not perception.sees(stage, viewer, viewer + Vector2(-120, 0)))
    Input.action_press("qa_dash")
    await physics_frame
    await physics_frame
    Input.action_release("qa_dash")
    assert(actor.transition == "dash")
    assert(actor.skill_cooldowns[0] > 5.9)

func _rogue(actor, target: Target) -> void:
    actor.dagger_hit(target, target.global_position)
    assert(is_equal_approx(target.health, 194.0), "One Rogue dagger should deal 6 damage")
    actor.dagger_hit(target, target.global_position)
    assert(is_equal_approx(target.health, 188.0), "Two Rogue daggers should deal 12 damage before poison")
    var dagger = preload("res://scripts/rogue_test_projectile.gd").new()
    actor.add_child(dagger)
    dagger.launch(actor, Vector2(-3000, -3000), Vector2(550, 0), "dagger")
    _check_travel_cap(dagger, 1024.0)
    assert(actor._commit_skill(1, Vector2.ZERO, actor.body.global_position))
    assert(is_zero_approx(actor.skill_cooldowns[1]))
    actor._step_skill(0.81)
    assert(is_equal_approx(actor.skill_cooldowns[1], 12.0))
    actor.test_health = 80.0
    _mutilate_kill(actor, target)
    assert(is_equal_approx(actor.test_health, 88.0))
    actor.take_test_damage(5.0)
    assert(is_equal_approx(actor.test_health, 88.0))
    target.alive = true
    target.health = 100.0
    assert(actor._commit_skill(2, Vector2.ZERO, target.global_position, target))
    assert(is_equal_approx(actor.untargetable_left, 0.3) and is_equal_approx(actor.skill_cooldowns[2], 7.0))
    assert(not preload("res://scripts/monster_wolf_ai.gd").can_detect_actor(actor))
    actor.mutilate_immunity_left = 0.0
    actor.take_test_damage(5.0)
    assert(is_equal_approx(actor.test_health, 84.0), "Armor reduces the hit after Swipe immunity ends")
    actor.test_health = 89.0
    _mutilate_kill(actor, target)
    assert(is_equal_approx(actor.test_health, 90.0), "Mutilate respects Rogue's new max HP")

func _mutilate_kill(actor, target: Target) -> void:
    target.alive = true
    target.health = 18.0
    actor.transition = "rogue_mutilate_strike"
    actor.active_slot = 3
    actor.skill_target = target
    actor.skill_time = 0.0
    actor.skill_duration = 0.8 / actor.MUTILATE_ANIMATION_RATE
    actor.skill_event_delivered = false
    actor._step_skill(0.5)
    assert(not target.alive)

func _archer(actor, target: Target) -> void:
    Input.action_press("qa_attack")
    await physics_frame
    await physics_frame
    assert(actor.transition == "bow_draw" and is_equal_approx(actor.current.get_playing_speed(), 1.8))
    Input.action_release("qa_attack")
    await physics_frame
    await physics_frame
    actor.rhythm_stacks = 3
    actor.rhythm_left = 5.0
    Input.action_press("qa_attack")
    for frame in range(60):
        await physics_frame
        if actor.transition == "bow_hold":
            break
    assert(actor.transition == "bow_hold")
    actor.charge_time = 0.0
    for frame in range(floori(actor.POWER_CHARGE_SECONDS * 0.7 * 60.0)):
        await physics_frame
    assert(actor.charge_time < actor.POWER_CHARGE_SECONDS)
    await physics_frame
    await physics_frame
    assert(is_equal_approx(actor.charge_time, actor.POWER_CHARGE_SECONDS), "At three Rhythm stacks the hold charges 30 percent faster by duration")
    actor.cancel_skill()
    Input.action_release("qa_attack")
    await physics_frame
    actor._activate_power_shot()
    assert(actor.prepared_arrows == 5 and is_zero_approx(actor.skill_cooldowns[1]) and not actor._power_shot_ready())
    for hit in range(6):
        actor.archer_arrow_hit(target, "power")
    assert(is_equal_approx(target.health, 132.5))
    assert(actor.marked[target.get_instance_id()].stacks == 5)
    actor.archer_arrow_hit(target, "barrage")
    assert(is_equal_approx(target.health, 117.5))
    actor.archer_arrow_hit(target, "rain")
    assert(is_equal_approx(target.health, 105.0))
    actor._begin_aim(3)
    actor._step_skill(0.279)
    assert(actor.skill_time < actor.skill_duration)
    actor.rhythm_stacks = 0
    actor._step_skill(0.4)
    assert(actor.skill_time < actor.skill_duration, "Losing Rhythm preserves earned prep progress")
    actor._step_skill(0.002)
    assert(actor.skill_time >= actor.skill_duration)
    actor.cancel_skill()
    for stacks in range(4):
        actor.rhythm_stacks = stacks
        var duration := 0.6 * (1.0 - 0.1 * stacks)
        actor._begin_aim(2)
        assert(is_equal_approx(actor.current.get_playing_speed(), 0.8 / duration))
        actor._step_skill(duration - 0.001)
        assert(actor.skill_time < actor.skill_duration)
        actor._step_skill(0.002)
        assert(actor.skill_time >= actor.skill_duration)
        actor.cancel_skill()
    actor._begin_aim(2)
    actor._commit_volley(2)
    assert(is_zero_approx(actor.skill_cooldowns[2]))
    actor._step_skill(0.249)
    assert(actor.shot_count == 1)
    assert(is_equal_approx(actor.current.get_playing_speed(), actor.RELEASE_ANIMATION_SPEED / 0.7))
    actor._step_skill(0.002)
    assert(actor.shot_count == 2)
    actor._step_skill(0.248)
    assert(actor.shot_count == 2)
    actor._step_skill(0.002)
    assert(actor.shot_count == 3)
    actor._step_skill(actor.RELEASE_SECONDS * 0.7 - 0.002)
    assert(is_zero_approx(actor.skill_cooldowns[2]))
    actor._step_skill(0.003)
    assert(is_equal_approx(actor.skill_cooldowns[2], 8.0))
    actor._begin_aim(3)
    Input.action_press("qa_dash")
    await physics_frame
    await physics_frame
    Input.action_release("qa_dash")
    assert(actor.transition == "dash" and is_equal_approx(actor.current.speed_scale, 1.0))
    assert(is_zero_approx(actor.skill_cooldowns[3]), "Dash during uncommitted Rain spends no cooldown")

func _paladin(actor, target: Target) -> void:
    actor._release_daggers(Vector2.RIGHT)
    assert(is_equal_approx(target.health, 192.0) and is_equal_approx(target.stun, 2.0))
    actor.test_health = 100.0
    actor._begin_paladin(1)
    actor._step_skill(0.299)
    assert(actor.transition == "rogue_mace_raise")
    actor._step_skill(0.002)
    assert(actor.transition == "rogue_mace_hold")
    actor.locked_recipient = target
    actor._deliver_cast()
    assert(is_equal_approx(target.health, 182.0) and is_equal_approx(target.stun, 0.5))
    assert(is_equal_approx(actor.test_health, 105.0))
    actor._cancel_active()
    actor.self_oath_remaining = 8.0
    actor._release_daggers(Vector2.RIGHT)
    assert(is_equal_approx(target.health, 173.2), "Self Oath increases the 8-damage mace hit by 10 percent")
    actor.receive_stage_damage(10.0)
    assert(is_equal_approx(actor.test_health, 99.0), "Self Oath reduces damage before Paladin Armor")
    actor.self_oath_remaining = 0.0
    actor._begin_paladin(2)
    Input.action_press("qa_skill_weapon")
    await physics_frame
    await physics_frame
    Input.action_release("qa_skill_weapon")
    assert(actor.transition == "rogue_guard_raise", "Guard must interrupt a committed animation")
    actor._cancel_active()
    actor._start_banner()
    actor.test_health = 100.0
    actor._heal_banner_allies()
    assert(is_equal_approx(actor.test_health, 104.0))
    assert(is_equal_approx(actor._get_move_speed(), 216.0))
    assert(is_equal_approx(actor.action_speed_multiplier(), 1.25))
    assert(is_zero_approx(actor.skill_cooldowns[3]))
    actor.banner_remaining = 0.001
    await physics_frame
    await physics_frame
    assert(actor.skill_cooldowns[3] > 15.9)
    assert(is_equal_approx(actor.action_speed_multiplier(), 1.0))

func _priest(actor, target: Target) -> void:
    actor._release_daggers(Vector2.RIGHT)
    assert(is_equal_approx(target.health, 194.0))
    var bolt = preload("res://scripts/priest_penance_bolt.gd").new()
    actor.add_child(bolt)
    bolt.launch(actor, Vector2(-3000, -3000), Vector2.RIGHT)
    _check_travel_cap(bolt, 1024.0)
    actor.test_health = 60.0
    actor._begin_cast(0)
    assert(is_equal_approx(actor.skill_duration, 0.7))
    actor._step_skill(0.7)
    actor._release_cast(0)
    actor._step_skill(0.25)
    assert(is_equal_approx(actor.test_health, 70.5), "The first weapon cast heals with its own Focus stack")
    assert(is_zero_approx(actor.skill_cooldowns[0]))
    actor._step_skill(0.351)
    assert(is_equal_approx(actor.skill_cooldowns[0], 2.0))
    actor._begin_cast(1)
    actor.cancel_skill()
    assert(is_zero_approx(actor.skill_cooldowns[1]), "Canceling Penance preparation spends no cooldown")
    actor._begin_cast(1)
    actor._step_skill(actor.skill_duration)
    assert(actor.transition == "rogue_priest_channel" and is_zero_approx(actor.skill_cooldowns[1]))
    actor._step_skill(actor.CHANNEL_LIMIT * 0.5)
    actor.cancel_skill()
    assert(is_equal_approx(actor.skill_cooldowns[1], 10.0), "Canceling Penance starts its proportional cooldown")
    actor._start_barrier()
    assert(is_equal_approx(actor.barrier_left, 8.0) and is_zero_approx(actor.skill_cooldowns[3]))
    assert(not actor._eligible(3))
    actor.barrier_left = 0.001
    await physics_frame
    await physics_frame
    assert(actor.skill_cooldowns[3] > 19.9)

func _fire(actor, target: Target) -> void:
    actor._release_daggers(Vector2.RIGHT)
    assert(is_equal_approx(target.health, 194.0) and actor.fire_status.is_empty(), "The staff deals base damage to an unlit enemy")
    actor._fireball_impact(target.global_position + Vector2(0, -30))
    assert(is_equal_approx(target.health, 180.0), "The Fireball that starts Burning deals base damage")
    var target_id := target.get_instance_id()
    assert(actor.fire_status[target_id].burn_left == 8.0, "The equipped passive extends Burning to eight seconds")
    actor._advance_fire_status(0.5)
    actor._release_daggers(Vector2.RIGHT)
    assert(is_equal_approx(target.health, 174.0) and is_equal_approx(actor.fire_status[target_id].burn_left, 7.5),
        "A staff hit deals normal damage to a burning enemy and leaves its timer unchanged")
    actor._fire_skill_hit(target, 4.0)
    assert(is_equal_approx(target.health, 169.4) and actor.fire_status[target_id].burn_left == 8.0,
        "The next Fire skill hit receives the flat bonus and refreshes Burning")
    var before := target.health
    actor._advance_fire_status(0.5)
    assert(is_equal_approx(target.health, before - 1.0), "Burn keeps its one-damage ticks and cadence on refresh")
    actor._advance_fire_status(7.5)
    assert(is_equal_approx(target.health, before - 8.0) and actor.fire_status.is_empty(), "Eight one-damage ticks finish the extended burn")
    before = target.health
    actor._fire_skill_hit(target, 4.0)
    assert(is_equal_approx(target.health, before - 4.0), "A skill receives no bonus when the previous burn has expired")
    actor._clear_burning()

    var stage: Node = actor.get_parent()
    var base_mage: Node = stage.create_party_actor(5, false, null, 2)
    base_mage.scorching_flames_equipped = false
    before = target.health
    base_mage._fire_skill_hit(target, 4.0)
    base_mage._fire_skill_hit(target, 4.0)
    assert(is_equal_approx(target.health, before - 8.0) and base_mage.fire_status[target_id].burn_left == 6.0,
        "Without Scorching Flames, hits deal base damage and refresh a six-second burn")
    before = target.health
    actor._fire_skill_hit(target, 4.0)
    assert(is_equal_approx(target.health, before - 4.6), "A Fire Mage skill benefits from another caster's active Burning")
    var rogue: Node = stage.create_party_actor(1, false, null, 3)
    before = target.health
    rogue._combat_hit(target, 4.0)
    assert(is_equal_approx(target.health, before - 4.0), "Other classes deal their normal damage to a burning enemy")
    before = target.health
    base_mage._advance_fire_status(6.0)
    assert(is_equal_approx(target.health, before - 6.0) and base_mage.fire_status.is_empty(), "Base Burning deals six one-damage ticks")
    base_mage.queue_free()
    rogue.queue_free()

    actor._begin_fire(1)
    var formation: AudioStreamPlayer
    for player in actor.class_audio.get_children():
        if player.get_meta("cue", "") == "formation":
            formation = player
    assert(is_instance_valid(formation))
    actor.skill_time = actor.FIRE_PREP
    actor._release_fire(1)
    assert(not formation.is_queued_for_deletion(), "The formation sound must finish naturally after cast release")
    assert(is_zero_approx(actor.skill_cooldowns[1]))
    actor.cancel_skill()
    assert(is_equal_approx(actor.skill_cooldowns[1], 6.0))
    assert(actor._place_wall(actor.body.global_position + Vector2(-400, 0)))
    actor._advance_wall_window(actor.wall_window)
    assert(actor.wall_cast_active and is_zero_approx(actor.skill_cooldowns[3]))
    var wall = actor.walls[0]
    wall._physics_process(wall.remaining)
    actor._advance_wall_window(0.0)
    assert(is_equal_approx(actor.skill_cooldowns[3], 12.0))

func _frost(actor, target: Target) -> void:
    actor._release_daggers(Vector2.RIGHT)
    assert(is_equal_approx(target.health, 194.0))
    actor._frost_projectile_hit(0, "icicle", target.global_position, target)
    assert(is_equal_approx(target.health, 181.0))
    actor._blizzard_shard_hit(target)
    assert(not target.frozen)
    actor._start_storm(target.global_position)
    assert(is_equal_approx(actor.storms[0].left, 18.0) and is_zero_approx(actor.skill_cooldowns[3]))
    assert(not actor._eligible(3))
    actor._advance_storms(18.0)
    assert(is_equal_approx(actor.skill_cooldowns[3], 12.0))

func _check_travel_cap(projectile: Node2D, expected_distance: float) -> void:
    var traveled := 0.0
    while not projectile.is_queued_for_deletion() and traveled <= expected_distance + 0.01:
        var start := projectile.global_position
        projectile._physics_process(0.1)
        var distance := start.distance_to(projectile.global_position)
        assert(distance > 0.0)
        traveled += distance
    assert(projectile.is_queued_for_deletion())
    assert(is_equal_approx(traveled, expected_distance))

func _arcane(actor, target: Target) -> void:
    actor._release_daggers(Vector2.RIGHT)
    assert(is_equal_approx(target.health, 194.0))
    actor._begin_arcane(0)
    assert(is_equal_approx(actor.skill_duration, 0.6))
    actor._step_skill(0.61)
    actor.arcane_target = target
    actor._release_arcane(0)
    assert(is_equal_approx(target.health, 172.0), "Blast and Fissile together deal 22")
    assert(is_zero_approx(actor.skill_cooldowns[0]))
    actor._step_skill(0.46)
    assert(is_equal_approx(actor.skill_cooldowns[0], 2.0))
    assert(is_equal_approx(actor.target_range_for_skill(0), 650.0))
    assert(is_equal_approx(actor.target_range_for_skill(1), 715.0))
    assert(is_equal_approx(actor.target_range_for_skill(2), 760.0))
    actor._begin_arcane(1)
    actor.cancel_skill()
    assert(is_zero_approx(actor.skill_cooldowns[1]), "Canceling Arcane Missiles preparation spends no cooldown")
    actor._begin_arcane(1)
    actor._step_skill(actor.skill_duration)
    actor.arcane_target = target
    actor._release_arcane(1)
    assert(actor.transition == "rogue_arcane_volley" and is_zero_approx(actor.skill_cooldowns[1]))
    actor.cancel_skill()
    assert(is_equal_approx(actor.skill_cooldowns[1], 8.0), "Canceling the active missile volley starts its full cooldown")
    actor._begin_arcane(2)
    actor._step_skill(0.81)
    assert(is_zero_approx(actor.skill_cooldowns[2]))
    Input.action_press("qa_dash")
    await physics_frame
    await physics_frame
    Input.action_release("qa_dash")
    assert(actor.transition == "dash" and actor.skill_cooldowns[2] > 11.9)
