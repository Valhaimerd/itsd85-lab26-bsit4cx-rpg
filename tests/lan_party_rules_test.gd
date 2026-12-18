extends SceneTree

const STAGE := preload("res://scenes/stages/Stage1/Stage1QA.tscn")
const MATCH := preload("res://scripts/multiplayer/lan_match.gd")
const STATUS := preload("res://scripts/player_status_icons.gd")

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var stage := STAGE.instantiate()
    stage.lan_managed = true
    stage.process_mode = Node.PROCESS_MODE_DISABLED
    root.add_child(stage)
    var game := MATCH.new()
    game.name = "LanMatch"
    game.stage = stage
    game.session = root.get_node("LanSession")
    game.config = {"attempt_id": 1, "players": [
        {"peer_id": 1, "seat": 0, "locked": 0, "name": "Warrior"},
        {"peer_id": 12, "seat": 1, "locked": 4, "name": "Priest"},
        {"peer_id": 42, "seat": 2, "locked": 2, "name": "Archer"},
        {"peer_id": 54, "seat": 3, "locked": 3, "name": "Paladin"},
    ]}
    stage.add_child(game)
    if not await game.prepare():
        _fail("LAN match could not prepare four actors and navigation.")
        return
    var warrior: Node = game.actors[1]
    var priest: Node = game.actors[12]
    var archer: Node = game.actors[42]
    var paladin: Node = game.actors[54]
    if game.living_players().size() != 4 or game.party_rows().size() != 3 or priest.get_node_or_null("SkillHUD") != null:
        _fail("Four party actors need one local HUD and three teammate rows.")
        return
    if warrior.max_health != warrior.BASE_HEALTH[0] or warrior.test_health != warrior.max_health or game.encounter.waves != game.encounter.scenario.waves:
        _fail("LAN setup must keep class base HP and the Scenario's configured wave counts.")
        return
    stage.process_mode = Node.PROCESS_MODE_INHERIT
    game.begin_play()
    var from: Vector2 = priest.body.global_position
    game._receive_controls(12, 1, 2, Vector2(0.0, 1.0), PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]), 2, 0, -2)
    for i in range(8):
        await physics_frame
    if priest.body.global_position.x <= from.x + 10.0 or absf(warrior.body.global_position.x - 960.0) > 1.0:
        _fail("A sequenced guest update must move only the guest's actor.")
        return
    game._receive_controls(12, 2, 0, Vector2.ZERO, PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]), 0, 2, -2)
    if not await _check_support_skills(game, warrior, priest, archer, paladin): return
    warrior.test_health = warrior.max_health * 0.5
    var start_health: float = warrior.test_health
    if priest.heal_recipient(warrior.body, 10.0) != 10.0 or warrior.test_health != start_health + 10.0:
        _fail("Radiant healing must update the actual party recipient.")
        return
    paladin.test_health = 1.0
    paladin.receive_stage_damage(999.0)
    game._step_party(0.0)
    paladin.mode = "downed"
    if game.living_players().has(paladin) or game.nearest_living(paladin.body.global_position) == paladin:
        _fail("A downed player remained an active AI target.")
        return
    archer.body.global_position = paladin.body.global_position
    game._step_revive(42, 0.5)
    if game.recoveries[54] != 2:
        _fail("An interrupted revive spent recovery budget.")
        return
    archer.lan_controls["qa_ally_revive"] = 1.0
    game._step_revive(42, 2.0)
    if game.recoveries[54] != 1 or paladin.mode != "reviving" or not is_equal_approx(paladin.test_health, paladin.max_health * 0.25):
        _fail("Teammate revival must restore 25% HP and spend one recovery.")
        return
    paladin.mode = "ghost"
    game.recover_ghosts()
    if game.recoveries[54] != 0 or paladin.mode != "reviving":
        _fail("Next-wave revival must share the same recovery budget.")
        return
    var regular: Node = game.encounter._manager(game.encounter.routes, true)
    regular.spawn(0, archer, false, archer.body.global_position + Vector2(256, 0))
    game.encounter.managers.append(regular)
    game.encounter.boss.retarget(archer)
    game.encounter.wave = game.encounter.waves.size() - 1
    game.encounter.state = game.State.ACTIVE
    game.encounter.wave_time_left = game.encounter.REGULAR_WAVE_SECONDS
    game.encounter.undefeated[regular.monster_owner.get_instance_id()] = regular.monster_owner
    var current_wave: int = game.encounter.wave
    regular.monster_owner.set_physics_process(false)
    game.encounter.set_physics_process(false)
    archer.mode = "downed"
    archer.body.global_position = warrior.body.global_position
    warrior.lan_controls["qa_ally_revive"] = 1.0
    game._step_revive(1, 0.5)
    if warrior.revive_progress <= 0.0 or game.revive_target.get(1) != 42:
        _fail("Departure test needs a revive in progress.")
        return
    paladin._drop_hammer(archer.body)
    game._peer_left(42)
    game._peer_left(42)
    if is_instance_valid(regular.monster_owner.target) or is_instance_valid(game.encounter.boss.monster_owner.target) or warrior.revive_progress != 0.0 or game.revive_target.has(1):
        _fail("Departure must clear affected monster and revive references before freeing the guest.")
        return
    await create_timer(0.45).timeout
    game.encounter._physics_process(0.0)
    if is_instance_valid(regular.monster_owner.target) or is_instance_valid(game.encounter.boss.monster_owner.target) or game.encounter.wave != current_wave or game.encounter.state != game.State.ACTIVE:
        _fail("The encounter must preserve the current wave without assigning a blind replacement.")
        return
    for survivor in game.actors.values():
        survivor.untargetable_left = 1.0
    var wolf: Node = regular.monster_owner
    wolf.global_position = warrior.body.global_position + Vector2(170, 0)
    wolf._update_perception(0.21)
    if is_instance_valid(wolf.target):
        _fail("The monster must avoid acquiring a temporarily untargetable player.")
        return
    warrior.untargetable_left = 0.0
    wolf._update_perception(0.21)
    if wolf.target != warrior or is_instance_valid(game.encounter.boss.monster_owner.target):
        _fail("The active controller should see the eligible player while dormant Leshen stays unassigned.")
        return
    if warrior.body.get_node("LanPlayerName").text != "Warrior":
        _fail("The overhead label must use the roster name.")
        return
    if not _check_chat_input(game, warrior):
        return
    var zero_aim := PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
    priest.aiming_slots[0] = true
    priest.set_skill_aim(0, Vector2(150, 0), Vector2(1100, 1200))
    priest.lan_controls.clear()
    game._receive_controls(12, 4, 0, Vector2.ZERO, zero_aim, 0, 0, -2)
    var cast_bit: int = 1 << game.ACTIONS.find("qa_skill_weapon")
    game._receive_controls(12, 3, 0, Vector2.ZERO, zero_aim, 0, cast_bit, game.CHAT_INPUT_RESET)
    game._apply_controls(12)
    if priest.aiming_slots[0] or priest.skill_aim[0] != Vector2.ZERO or priest.skill_world[0] != Vector2.ZERO or not priest.lan_released.is_empty():
        _fail("A neutral motion packet must not bypass the chat reset of a held remote cast.")
        return
    priest.body.global_position = warrior.body.global_position
    priest.grant_absorption(warrior.body, 5.0)
    priest._start_barrier()
    if not _require(game.local_status_effects(warrior).has("barrier") and game.party_shield(1) > 0.0,
        "Departure check needs active Priest protection"): return
    game._peer_left(12)
    await process_frame
    if not _require(not game.local_status_effects(warrior).has("barrier") and game.party_shield(1) == 0.0,
        "Priest departure must clear Barrier and allied shielding"): return

    paladin.mode = "alive"
    paladin.test_health = paladin.max_health
    paladin.body.global_position = warrior.body.global_position
    paladin._start_banner()
    if not _require(warrior.in_battle_banner(), "Departure check needs an active Banner"): return
    game._peer_left(54)
    await process_frame
    await process_frame
    if not _require(not warrior.in_battle_banner() and not game.local_status_effects(warrior).has("battle_banner"),
        "Paladin departure must remove the Banner and its speed bonus"): return
    print("PASS: Party input, chat input isolation, healing, revive, safe departure, and Scenario values.")
    stage.queue_free()
    await process_frame
    await process_frame
    quit()

func _check_support_skills(game: Node, warrior: Node, priest: Node, archer: Node, paladin: Node) -> bool:
    game.encounter.defer_start = true
    paladin.body.global_position = Vector2(960, 1280)
    warrior.body.global_position = Vector2(1050, 1280)
    priest.body.global_position = Vector2(1060, 1280)
    archer.body.global_position = Vector2(1520, 1280)
    warrior.test_health = 50.0
    archer.test_health = 50.0
    paladin._start_banner()
    var banner: Dictionary = game.local_status_effects(warrior)
    if not _require(banner.has("battle_banner") and not game.local_status_effects(archer).has("battle_banner"),
        "Battle Banner must be visible only to allies inside the aura"): return false
    if not _require((is_equal_approx(warrior.movement_speed_multiplier(), 1.20) and
        is_equal_approx(warrior.action_speed_multiplier(), 1.25)), "Battle Banner must increase both speeds"): return false
    if not _require(STATUS.describe(banner)[0].description.contains("25%"), "Banner's tooltip must explain the action speed buff"): return false
    await physics_frame
    await physics_frame
    if not _require(is_equal_approx(warrior._get_move_speed(), 216.0) and is_equal_approx(warrior.animation_rate, 1.25),
        "Banner must modify the Warrior's movement and live action playback"): return false
    await create_timer(2.12).timeout
    if not _require(is_equal_approx(warrior.test_health, 54.0) and is_equal_approx(archer.test_health, 50.0),
        "The moving Banner must heal only players inside it"): return false
    paladin.body.global_position.x = 1450.0
    if not _require(not game.local_status_effects(warrior).has("battle_banner") and game.local_status_effects(archer).has("battle_banner"),
        "Banner membership must move with the Paladin"): return false
    paladin.mode = "downed"
    if not _require(game.local_status_effects(archer).has("battle_banner"), "Downing a Paladin keeps the active Banner until expiry"): return false
    paladin.mode = "alive"
    paladin.banner_remaining = 0.01
    await physics_frame
    await physics_frame
    if not _require(not game.local_status_effects(archer).has("battle_banner"), "Banner must clear on expiry"): return false

    paladin.body.global_position = Vector2(960, 1280)
    paladin._drop_hammer(warrior.body)
    warrior.mode = "downed"
    await create_timer(0.40).timeout
    warrior.mode = "alive"
    if not _require(not game.local_status_effects(warrior).has("divine_oath"), "A downed target must not gain a delayed Oath"): return false
    paladin._drop_hammer(warrior.body)
    await create_timer(0.42).timeout
    var hp: float = warrior.test_health
    warrior.receive_stage_damage(10.0)
    if not _require(is_equal_approx(hp - warrior.test_health, 6.0) and is_equal_approx(warrior._oath_damage(10.0), 11.0),
        "Oath must modify both damage directions while Armor applies after incoming mitigation"): return false
    paladin._drop_hammer(warrior.body)
    await create_timer(0.42).timeout
    if not _require(warrior.body.oath_left > 7.7 and is_equal_approx(warrior._oath_damage(10.0), 11.0),
        "A new Oath refreshes the timer and keeps one damage multiplier"): return false
    warrior.body.oath_left = 0.01
    await physics_frame
    await physics_frame
    if not _require(not game.local_status_effects(warrior).has("divine_oath"), "Oath must clear on expiry"): return false
    warrior.body.global_position.x = paladin.body.global_position.x + paladin.CAST_RANGE + 50.0
    paladin.active_slot = 2
    paladin.locked_recipient = warrior.body
    paladin._deliver_cast()
    await create_timer(0.4).timeout
    if not _require(warrior.body.oath_left == 0.0 and paladin.oath_remaining() == 0.0,
        "An explicitly targeted ally leaving cast range must not redirect Oath to the Paladin"): return false
    warrior.body.global_position = Vector2(1050, 1280)

    archer.body.global_position = Vector2(1130, 1280)
    paladin.body.global_position = Vector2(1530, 1280)
    warrior.test_health = 50.0
    archer.test_health = 50.0
    paladin.test_health = 50.0
    priest.active_slot = 2
    priest._deliver_cast()
    if not _require(is_equal_approx(warrior.test_health, 68.9) and is_equal_approx(archer.test_health, 65.75) and paladin.test_health == 50.0,
        "Circle boosts the heal based on each eligible ally's maximum HP"): return false
    var priest_status: Dictionary = game.local_status_effects(priest)
    if not _require(priest_status.get("healing_focus", [0.0, 0])[1] == 1 and not game.local_status_effects(warrior).has("healing_focus")
        and not game.local_status_effects(archer).has("healing_focus"), "A Circle cast grants one Focus stack to the Priest alone"): return false
    priest.active_slot = 0
    priest.locked_recipient = warrior.body
    hp = warrior.test_health
    priest._deliver_cast()
    if not _require(is_equal_approx(warrior.test_health - hp, 11.0) and game.local_status_effects(priest).get("healing_focus", [0.0, 0])[1] == 2,
        "Radiant Burst adds a stack and uses it immediately"): return false
    priest._step_healing_focus(0.5)
    warrior.test_health = warrior.max_health
    priest._deliver_cast()
    if not _require(priest.healing_focus_left == 8.0 and priest.healing_focus_stacks == 3,
        "A valid cast at full HP still grants a stack and refreshes Focus"): return false
    priest.grant_absorption(warrior.body, 5.0)
    if not _require(is_equal_approx(game.party_shield(1), 5.75), "Allies receive shield absorption boosted by the Priest's Focus"): return false
    priest._start_barrier()
    warrior.body.global_position.x = priest.barrier_center.x + priest.BARRIER_RADIUS - 1.0
    var shield: float = game.party_shield(1)
    hp = warrior.test_health
    warrior.receive_stage_damage(10.0)
    if not _require(game.local_status_effects(warrior).has("barrier") and warrior.test_health == hp and game.party_shield(1) == shield,
        "Barrier must block direct hits before consuming Penance from the same Priest"): return false
    var poison: Node = warrior.get_node("MonsterQAPoison")
    poison.apply_poison()
    poison._physics_process(1.0)
    if not _require(warrior.test_health == hp - 1.0 and game.party_shield(1) == shield,
        "Poison bypasses Armor and retains its Barrier and Penance bypass"): return false
    poison.stacks.clear()
    warrior.body.global_position.x = priest.barrier_center.x + priest.BARRIER_RADIUS + 1.0
    warrior.receive_stage_damage(2.0)
    if not _require(is_equal_approx(game.party_shield(1), shield), "A fully armored hit must not spend Penance"): return false
    warrior.receive_stage_damage(4.0)
    if not _require(not game.local_status_effects(warrior).has("barrier") and is_equal_approx(game.party_shield(1), shield - 2.0),
        "Leaving Barrier must expose Penance to the portion of the hit remaining after Armor"): return false
    priest.barrier_left = 0.01
    await physics_frame
    await physics_frame
    if not _require(not is_instance_valid(priest.barrier_body), "Barrier must remove its collider on timer expiry"): return false
    priest._start_barrier()
    priest.mode = "downed"
    await physics_frame
    await physics_frame
    if not _require(priest.barrier_left == 0.0 and not is_instance_valid(priest.barrier_body),
        "A downed Priest must not leave a projectile-blocking Barrier after protection ended"): return false
    priest.mode = "alive"
    priest._step_recipient_states(8.1)
    priest._step_healing_focus(8.1)
    if not _require(game.party_shield(1) == 0.0 and not game.local_status_effects(priest).has("healing_focus"),
        "Expired Penance and Focus must clear from their owners' HUDs"): return false
    warrior.body.global_position = Vector2(960, 1280)
    var archer_position: Vector2 = archer.body.global_position
    var paladin_position: Vector2 = paladin.body.global_position
    var archer_health: float = archer.test_health
    var paladin_health: float = paladin.test_health
    archer.mode = "downed"
    paladin.mode = "ghost"
    archer.body.global_position = priest.body.global_position + Vector2(130, 0)
    paladin.body.global_position = priest.body.global_position + Vector2(150, 0)
    priest.active_slot = 2
    priest._deliver_cast()
    if not _require(archer.test_health == archer_health and paladin.test_health == paladin_health,
        "Circle must exclude downed and ghost party members even within its area"): return false
    archer.mode = "alive"
    paladin.mode = "alive"
    priest.penance_impact(archer.body.global_position + Vector2(0, -40), archer.body)
    if not _require(is_equal_approx(game.party_shield(42), 4.2) and game.party_shield(1) == 0.0,
        "Penance can shield the bystander when aimed at them, independently of the previous target"): return false
    priest._step_recipient_states(8.1)
    archer.body.global_position = archer_position
    paladin.body.global_position = paladin_position
    priest._step_healing_focus(8.1)
    game.encounter.defer_start = false
    return true

func _require(condition: bool, message: String) -> bool:
    if not condition:
        _fail(message)
    return condition

func _check_chat_input(game: Node, warrior: Node) -> bool:
    Input.action_press("qa_attack")
    game._sample_local_input(0.0)
    game._on_chat_composing_changed(true)
    game._sample_local_input(0.0)
    game._apply_controls(1)
    if not warrior.lan_controls.is_empty() or not warrior.lan_pressed.is_empty() or not warrior.lan_released.is_empty():
        _fail("Opening chat must discard queued input without releasing a cast.")
        return false
    game._on_chat_composing_changed(false)
    game._sample_local_input(0.0)
    game._apply_controls(1)
    if warrior.lan_controls.has("qa_attack"):
        _fail("A key held through chat close must wait for a fresh press.")
        return false
    Input.action_release("qa_attack")
    game._sample_local_input(0.0)
    game._apply_controls(1)
    if warrior.lan_released.has("qa_attack"):
        _fail("Releasing a suppressed key must not fire a combat action.")
        return false
    Input.action_press("qa_attack")
    game._sample_local_input(0.0)
    game._apply_controls(1)
    Input.action_release("qa_attack")
    if not warrior.lan_pressed.has("qa_attack"):
        _fail("Combat input must resume on a fresh press after chat.")
        return false
    game._on_chat_composing_changed(true)
    game._sample_local_input(0.0)
    game._apply_controls(1)
    Input.action_press("qa_attack")
    Input.action_release("qa_attack")
    game._on_chat_composing_changed(false)
    game._sample_local_input(0.0)
    game._apply_controls(1)
    if warrior.lan_pressed.has("qa_attack") or warrior.lan_released.has("qa_attack"):
        _fail("Typing and closing chat in the same frame must consume the input edge.")
        return false
    return true

func _fail(message: String) -> void:
    printerr("FAIL: ", message)
    quit(1)
