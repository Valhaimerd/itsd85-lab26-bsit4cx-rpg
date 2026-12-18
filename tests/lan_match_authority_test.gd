extends SceneTree

const STAGE := preload("res://scenes/stages/Stage1/Stage1QA.tscn")
const MATCH := preload("res://scripts/multiplayer/lan_match.gd")
const PEERS := [1, 12, 42, 54]
const BASIC := ["qa_skill_weapon", "qa_attack", "qa_attack", "qa_skill_weapon"]
const MAGIC := ["qa_skill_weapon", "qa_skill_weapon", "qa_skill_weapon", "qa_skill_2"]
var failures := 0
var sequence := 0

class DamageProbe extends Node2D:
    var damage := 0.0

    func receive_test_hit(amount: float) -> bool:
        damage = amount
        return true

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    await _exercise([0, 1, 2, 3], BASIC)
    await _exercise([4, 5, 6, 7], MAGIC)
    print("LAN_MATCH_AUTHORITY failures: ", failures)
    quit(0 if failures == 0 else 1)

func _exercise(classes: Array, actions: Array) -> void:
    var stage := STAGE.instantiate()
    stage.lan_managed = true
    stage.process_mode = Node.PROCESS_MODE_DISABLED
    root.add_child(stage)
    var game := MATCH.new()
    game.name = "LanMatch"
    game.stage = stage
    game.session = root.get_node("LanSession")
    var party := []
    for seat in range(PEERS.size()):
        party.append({"peer_id": PEERS[seat], "seat": seat, "locked": classes[seat], "name": "P%d" % (seat + 1)})
    game.config = {"attempt_id": classes[0] + 1, "players": party}
    stage.add_child(game)
    var prepared := await game.prepare()
    _check(prepared, "LAN stage must prepare %s and navigation." % [classes])
    if not prepared:
        stage.queue_free()
        return
    stage.process_mode = Node.PROCESS_MODE_INHERIT
    game.begin_play()
    await create_timer(0.15).timeout
    if classes[0] == 0:
        _check_freed_manager(game)
    game.actors[1].test_health = 40.0
    var guest_arrow_count := 0
    if classes[0] == 0:
        guest_arrow_count = game.actors[42].arrows
    _send(game, actions, true, true)
    for _i in range(12):
        await create_timer(0.09).timeout
        _send(game, actions, true, false)
    if classes[0] == 0:
        _check(game.actors[1].whirlwind_left > 0.0, "Warrior accepts the Whirlwind toggle.")
        _check(game.actors[12].current != null, "Rogue initializes and simulates through held basic strikes.")
        _check(game.actors[42].transition == "bow_hold", "Archer holds a drawn shot.")
        _check(game.actors[54].guard_active, "Paladin accepts the Guard toggle.")
        var zero_aim := PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
        game._receive_controls(42, sequence + 2, 0, Vector2.ZERO, zero_aim, 0, 0, -2)
        await physics_frame
        await physics_frame
        _check(game.actors[42].transition == "bow_hold" and game.actors[42].arrows == guest_arrow_count, "A newer motion-only release level must leave the bow drawn until the reliable edge.")
    else:
        _check(game.actors[1].transition == "rogue_priest_hold", "Priest holds the prepared Radiant Burst.")
        _check(game.actors[12].transition == "rogue_fire_aim", "Fire Mage holds the native Fireball aim.")
        _check(game.actors[42].transition == "rogue_frost_aim", "Frost Mage holds the prepared Icicle.")
        _check(game.actors[54].transition == "rogue_arcane_channel" and is_instance_valid(game.actors[54].beam_line), "Arcane Mage channels Beam while held.")
    _send(game, actions, false, true)
    await create_timer(0.36).timeout
    if classes[0] == 0:
        _check(game.actors[42].arrows == guest_arrow_count - 1, "Archer release consumes exactly one arrow.")
        _check(game.actors[42].bow_aim.is_equal_approx(Vector2(1, 1).normalized()), "Archer must fire from the reliable down-right release aim when motion samples omitted that turn.")
        await _check_oath(game)
        _check_monster_aggro(game)
    else:
        _check(game.actors[1].test_health > 40.0, "Priest release applies healing on the host.")
        _check(not is_instance_valid(game.actors[54].beam_line), "Arcane Beam stops on release.")
        var deadline := Time.get_ticks_msec() + 2000
        while Time.get_ticks_msec() < deadline and (game.actors[12].skill_cooldowns[0] == 0.0 or game.actors[42].skill_cooldowns[0] == 0.0):
            await physics_frame
        _check(game.actors[12].skill_cooldowns[0] > 0.0, "Fireball recovery starts a host-owned cooldown.")
        _check(game.actors[42].skill_cooldowns[0] > 0.0, "Icicle recovery starts a host-owned cooldown.")
        await _check_host_support(game)
    stage.queue_free()
    await create_timer(0.1).timeout

func _check_monster_aggro(game: Node) -> void:
    var frontliner: Node = game.actors[1]
    var archer: Node = game.actors[42]
    var support: Node = game.actors[54]
    var other: Node = game.actors[12]
    var at := Vector2(972, 1280)
    frontliner.body.global_position = at + Vector2(25, 0)
    archer.body.global_position = at + Vector2(130, 0)
    support.body.global_position = at + Vector2(200, 0)
    other.body.global_position = at + Vector2(1000, 0)
    var manager: Node = game.encounter._manager(game.encounter.routes)
    game.encounter.managers.append(manager)
    manager.spawn(0, support, false, at)
    var wolf = manager.monster_owner
    wolf.appearance_locked = false
    _check(wolf._update_perception(0.01) and wolf.target == frontliner, "A spawn seed must not override closer visible P1.")
    frontliner.mode = "downed"
    game.encounter.refresh_party_targets()
    _check(wolf.target == frontliner, "The encounter should leave target selection to the controller.")
    _check(wolf._update_perception(0.01) and wolf.target == archer, "When P1 goes down the monster should acquire the nearby guest.")
    wolf.state = "warning"
    game._peer_left(42)
    _check(wolf.target == null and wolf.state == "warning", "Departure must remove the target without replacing the committed attack.")
    wolf.state = "idle"
    _check(wolf._update_perception(0.21) and wolf.target == support, "The nearest surviving eligible player should become the next combat target.")
    frontliner.mode = "reviving"
    _check(not wolf._sees_actor(frontliner), "A reviving P1 must remain ineligible.")
    frontliner.mode = "alive"
    _check(wolf._sees_actor(frontliner), "A revived P1 can be seen normally again.")


func _check_freed_manager(game: Node) -> void:
    var retired := Node2D.new()
    var active_boss: Node2D = game.encounter.boss
    game.encounter.boss = retired
    game.encounter.managers.append(retired)
    retired.free()
    game.encounter.refresh_party_targets()
    game.encounter.boss = active_boss
    _check(game.encounter.managers.is_empty(), "Retargeting must purge freed managers before the typed call.")

func _check_host_support(game: Node) -> void:
    var priest: Node = game.actors[1]
    var guest: Node = game.actors[12]
    var observer: Node = game.actors[42]
    priest.body.global_position = Vector2(960, 1280)
    guest.body.global_position = Vector2(1100, 1280)
    observer.body.global_position = Vector2(1300, 1280)
    game.actors[54].body.global_position = Vector2(1400, 1280)
    await physics_frame
    priest.facing = 1
    priest.set_skill_aim(1, Vector2.RIGHT * 100.0, guest.body.global_position)
    var bolt: Node2D = priest._launch_bolt()
    for frame in range(45):
        if not is_instance_valid(bolt):
            break
        await physics_frame
    var rows: Array = game.party_rows()
    _check(is_equal_approx(float(rows[0].get("shield", 0.0)), 4.2), "A live ally hit must use the host Priest's retained Focus stack.")
    _check(is_zero_approx(float(rows[1].get("shield", 0.0))), "The bystander's health bar must remain unshielded.")
    var guest_status: Dictionary = game._owner_skill_state(12, guest)[5]
    _check(guest_status.has("penance_absorption") and not guest_status.has("healing_focus"), "The guest receives Penance while the Priest owns Focus.")
    _check(not game._owner_skill_state(42, observer)[5].has("penance_absorption"), "An ally without a shield cannot display Penance.")
    var guest_hp: float = guest.test_health
    guest.receive_stage_damage(2.0)
    _check(is_equal_approx(guest.test_health, guest_hp), "The guest's shield absorbs a full hit at zero Armor.")
    _check(is_equal_approx(float(game.party_rows()[0].get("shield", 0.0)), 2.2), "The health bar sees the remaining boosted shield.")
    guest.receive_stage_damage(2.2)
    _check(is_equal_approx(guest.test_health, guest_hp), "The remaining shield absorbs the next hit.")
    _check(not game._owner_skill_state(12, guest)[5].has("penance_absorption"), "A depleted shield vanishes immediately from the outgoing status view.")
    priest._start_barrier()
    guest.body.global_position = priest.body.global_position
    _check(game._owner_skill_state(12, guest)[5].has("barrier"), "Allies inside the host Barrier receive the icon.")
    guest.body.global_position.x += priest.BARRIER_RADIUS + 20.0
    _check(not game._owner_skill_state(12, guest)[5].has("barrier"), "Leaving Barrier removes its icon.")

func _check_oath(game: Node) -> void:
    var caster: Node = game.actors[54]
    var recipient: Node = game.actors[42]
    var bystander: Node = game.actors[12]
    var probe := DamageProbe.new()
    game.add_child(probe)
    caster._drop_hammer(recipient.body)
    recipient.archer_arrow_hit(probe, "barrage")
    _check(is_equal_approx(probe.damage, 12.0), "Oath grants no damage before hammer impact.")
    await create_timer(0.45).timeout
    _check(recipient.body.oath_left > 0.0 and is_zero_approx(caster.oath_remaining()), "Oath applies only to the selected guest.")
    recipient.archer_arrow_hit(probe, "basic")
    _check(is_equal_approx(probe.damage, 11.0), "Oath boosts the guest's basic damage by ten percent.")
    recipient.archer_arrow_hit(probe, "barrage")
    _check(is_equal_approx(probe.damage, 13.2), "Oath boosts the guest's skill damage by ten percent.")
    bystander._combat_hit(probe, 10.0)
    _check(is_equal_approx(probe.damage, 10.0), "Oath does not boost a bystander.")
    var recipient_hp: float = recipient.test_health
    recipient.receive_stage_damage(10.0)
    _check(is_equal_approx(recipient_hp - recipient.test_health, 8.0), "Oath reduces the Archer's hit at zero Armor.")
    var owner_state: Array = game._owner_skill_state(42, recipient)
    var status: Dictionary = owner_state[4]
    _check(owner_state.size() > 5 and owner_state[5].has("divine_oath"), "Recipient status strip must contain Oath.")
    _check(is_equal_approx(float(status.get("oath_left", 0.0)), float(recipient.body.oath_left)), "The guest HUD receives the host-owned Oath timer.")
    caster.self_oath_remaining = 8.0
    caster.body.oath_left = 8.0
    caster._combat_hit(probe, 8.0)
    _check(is_equal_approx(probe.damage, 8.8), "Overlapping Oaths apply one outgoing multiplier.")
    caster.guard_active = false
    var caster_hp: float = caster.test_health
    caster.receive_stage_damage(10.0)
    _check(is_equal_approx(caster_hp - caster.test_health, 6.0), "Overlapping Oaths reduce an incoming hit only once before Armor.")
    recipient.body.oath_left = 0.001
    await physics_frame
    await physics_frame
    recipient.archer_arrow_hit(probe, "barrage")
    _check(is_equal_approx(probe.damage, 12.0), "Oath damage expires with the host-owned timer.")
    probe.queue_free()

func _send(game: Node, actions: Array, held: bool, edge: bool) -> void:
    sequence += 1
    if held:
        Input.action_press(actions[0])
    else:
        Input.action_release(actions[0])
    for i in range(1, PEERS.size()):
        var mask := 1 << MATCH.ACTIONS.find(actions[i])
        var aim := PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
        if actions == BASIC and i == 2 and edge and not held:
            aim[0] = Vector2(1, 1).normalized()
        game._receive_controls(PEERS[i], sequence, mask if held else 0, Vector2.ZERO, aim,
            mask if edge and held else 0, mask if edge and not held else 0, -2)

func _check(ok: bool, message: String) -> void:
    if not ok:
        failures += 1
        printerr("FAIL: ", message)
