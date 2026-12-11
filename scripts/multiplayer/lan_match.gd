extends Node

signal match_finished(result: Dictionary)

const ENCOUNTER := preload("res://scripts/stages/ancient_forest/stage1_encounter.gd")
const CINEMATIC := preload("res://scripts/stages/ancient_forest/stage1_cinematic.gd")
const EFFECT_PRESENTATION := preload("res://scripts/multiplayer/lan_effect_presentation.gd")
const MONSTER_CATALOG = preload("res://scripts/forest_monster_catalog.gd")
const MONSTERS := preload("res://scripts/game_terrain_monsters.gd")
const PERCEPTION := preload("res://scripts/terrain_perception.gd")
const SKILL_LIGHT := preload("res://scripts/terrain_skill_light.gd")
const PROJECTILE_PERCEPTION := preload("res://scripts/projectile_perception.gd")
const CHAT_VIEW := preload("res://scripts/ui/lan_party_chat.gd")
const BADGES := preload("res://scripts/ui/player_badge_style.gd")
const ACTOR_POSE_BUFFER := preload("res://scripts/multiplayer/lan_actor_pose_buffer.gd")
const PLAYER_STATUS := preload("res://scripts/player_status_icons.gd")
const NAME_BADGE_WIDTH := 34.0
const NAME_BADGE_GAP := 5.0
# The existing effect flag reserves 0 and 1 for projectile flight and contact.
const ATTACHED_EFFECT_VIEW_BASE := 2
const State := ENCOUNTER.State
const INTERVAL := 0.05
const STALE_INPUT_MSEC := 350
const CHAT_INPUT_RESET := -3
const CAST_ACTIONS := ["qa_attack", "qa_skill_weapon", "qa_skill_1", "qa_skill_2", "qa_skill_3"]
const REVIVE_RANGE := 96.0
const REVIVE_SECONDS := 2.0
const DOWN_SECONDS := 30.0
const RECOVERIES := 2
const ACTIONS := [
    "qa_left", "qa_right", "qa_jump", "qa_crouch", "qa_attack", "qa_dash", "qa_kick",
    "qa_skill_weapon", "qa_skill_1", "qa_skill_2", "qa_skill_3", "qa_cancel_skill",
    "qa_ally_revive", "qa_aim_left", "qa_aim_right", "qa_aim_up", "qa_aim_down",
]
const HUD_FIELDS := [
    "whirlwind_left", "throw_aiming", "wild_left", "berserk_left", "passive_stacks", "passive_stack_left",
    "arrows", "rhythm_stacks", "rhythm_left", "prepared_arrows", "power_remaining",
    "self_oath_remaining", "banner_remaining", "guard_active", "active_slot", "aiming_slots",
    "barrier_left", "barrier_center", "wall_remaining", "blink_aiming", "charge_time",
    "mutilate_immunity_left", "breath_active", "skill_time", "cast_delivered",
    "suppressed_slots", "target_selector_moved", "press_order", "bow_aim", "rain_target",
    "rain_valid", "fire_target", "fire_target_valid", "frost_target", "frost_target_valid",
    "throw_charge", "keyboard_cursor", "keyboard_cursor_active", "recovery_cooldown_slot",
    "wall_window", "ammo_recharge_elapsed", "inside_banner", "blizzard_active",
]

var stage: Node2D
var session: Node
var config: Dictionary = {}
var encounter: Node2D
var cinematic: CanvasLayer
var overlay: CanvasLayer
var actors: Dictionary = {}
var players: Dictionary = {}
var mobs: Dictionary = {}
var incoming_mobs: Dictionary = {}
var downed: Dictionary = {}
var recoveries: Dictionary = {}
var revive_target: Dictionary = {}
var revive_elapsed: Dictionary = {}
var pending_edges: Dictionary = {}
var input_frames: Dictionary = {}
var actor_poses: Dictionary = {}
var actor_shields: Dictionary = {}
var received_status: Dictionary = {}
var actor_epoch: Dictionary = {}
var sent_action: Dictionary = {}
var mob_positions: Dictionary = {}
var party_chat: Control
var owner_state_epoch := 0
var incoming_revive_progress := 0.0
var local_id := 1
var attempt := -1
var ready_to_play := false
var active := false
var revealed := false
var finished := false
var in_cinematic := false
var menu_open := false
var chat_composing := false
var chat_release_required := 0
var host := false
var input_elapsed := 0.0
var snapshot_elapsed := 0.0
var outgoing_sequence := 0
var last_held := 0
var next_mob_id := 2
var pending_cancel := -2
var panel_payload: Array = []
var next_effect_id := 1
var effect_sources: Dictionary = {}
var effect_replicas: Dictionary = {}
var queued_visuals: Array[WeakRef] = []
var queued_sounds: Array[WeakRef] = []
var effects: Node2D
var render_epoch := 0
var state := State.OPENING
var player: Node2D:
    get: return stage.player
var undefeated: Dictionary:
    get: return mobs

func _ready() -> void:
    process_mode = Node.PROCESS_MODE_ALWAYS
    process_physics_priority = -120
    multiplayer.peer_disconnected.connect(_peer_left)

func prepare() -> bool:
    if not is_instance_valid(stage) or not is_instance_valid(session):
        return false
    attempt = int(config.get("attempt_id", -1))
    local_id = multiplayer.get_unique_id()
    host = multiplayer.is_server()
    for data in config.get("players", []):
        var peer: int = data.peer_id
        var seat: int = data.seat + 1
        if actors.has(peer):
            return false
        var actor: Node2D = stage.create_party_actor(int(data.locked), peer == local_id, self, seat, not host)
        if not is_instance_valid(actor):
            return false
        actor.set_meta("monster_target_seat", seat)
        actors[peer] = actor
        players[peer] = data
        recoveries[peer] = RECOVERIES
        pending_edges[peer] = []
        actor.set_process_input(false)
        _add_name(actor, data.name, seat)
        _add_revive_indicator(actor)
        actor.body.set_meta("lan_avatar_layer", actor.body.visibility_layer)
        if peer != local_id:
            actor.body.visibility_layer = 0
            actor.body.get_node("CharacterLight").enabled = false
            actor.body.get_node("LanReviveIndicator").visibility_layer = 0
        if host:
            _bind_skill_feedback(peer, actor)
    if not actors.has(local_id) or not actors.has(1):
        return false
    overlay = stage.player.get_node("InGameOverlay")
    overlay.configure_session("host" if host else "guest")
    overlay.process_mode = Node.PROCESS_MODE_DISABLED
    overlay.hide()
    overlay.quit_requested.connect(func(_role: String): session.leave_room())
    overlay.overlay_changed.connect(_on_overlay_changed)
    _setup_chat()
    _configure_teammate_portraits()
    if host:
        stage.get_node("Terrain").process_mode = Node.PROCESS_MODE_ALWAYS
        encounter = ENCOUNTER.new()
        encounter.name = "Encounter"
        encounter.stage = stage
        encounter.player = stage.player
        encounter.lan_match = self
        encounter.defer_start = true
        encounter.monster_spawned.connect(_register_monster)
        encounter.cinematic_changed.connect(_send_cinematic)
        encounter.wave_cue.connect(_send_wave_cue)
        encounter.finished.connect(_finish)
        stage.add_child(encounter)
        cinematic = encounter.cinematic
        while is_inside_tree() and encounter.preparing_navigation:
            await get_tree().physics_frame
        if not is_inside_tree():
            return false
        get_tree().node_added.connect(_track_visual)
    else:
        effects = Node2D.new()
        effects.name = "ReplicatedEffects"
        add_child(effects)
        cinematic = CINEMATIC.new()
        cinematic.stage = stage
        cinematic.player = stage.player
        cinematic.lan_match = self
        cinematic.defer_ambience = true
        stage.add_child(cinematic)
        _spawn_replica(1, 10, stage.to_global(Vector2(41.5, 8.0) * stage.CELL))
        _render_panel([false, "WAVE 1 STARTS IN", "10s", stage.get_scenario().waves[0].size(), 0, -1, false, -1])
        var hints := preload("res://scripts/stages/ancient_forest/stage1_enemy_hints.gd").new()
        hints.name = "EnemyHints"
        hints.encounter = self
        stage.add_child(hints)
    ready_to_play = true
    session.room_changed.connect(_apply_roster)
    return true

func reveal() -> void:
    if not ready_to_play or revealed:
        return
    revealed = true
    var hud: Node = stage.player.get_node("SkillHUD") as CanvasLayer
    hud.process_mode = Node.PROCESS_MODE_ALWAYS
    hud.set_process_input(false)
    overlay.process_mode = Node.PROCESS_MODE_ALWAYS
    overlay.show()

func begin_play() -> void:
    if not ready_to_play or active or finished:
        return
    reveal()
    active = true
    stage.get_node("Terrain").process_mode = Node.PROCESS_MODE_INHERIT
    var hud: Node = stage.player.get_node("SkillHUD") as CanvasLayer
    hud.set_process_input(true)
    overlay.process_mode = Node.PROCESS_MODE_ALWAYS
    _layout_chat()
    _refresh_chat_availability()
    if host:
        encounter.begin_play()
    else:
        cinematic.start_ambience()

func remaining() -> int:
    if panel_payload.is_empty():
        return 0
    return int(panel_payload[1]) if panel_payload[0] else int(panel_payload[4])

func living_players() -> Array:
    var living: Array = []
    for peer in actors:
        var actor = actors[peer]
        if is_instance_valid(actor) and actor.mode in ["alive", "reviving"] and actor.test_health > 0.0:
            living.append(actor)
    return living

func nearest_living(at: Vector2, retain: Node = null) -> Node:
    var living := living_players()
    if is_instance_valid(retain) and retain in living and retain.is_targetable():
        return retain
    return _nearest(living.filter(func(actor): return actor.is_targetable()), at)

func nearest_injured(at: Vector2) -> Node:
    return _nearest(living_players().filter(func(actor): return actor.mode == "alive" and actor.test_health < actor.max_health), at)

func _nearest(candidates: Array, at: Vector2) -> Node:
    var best := INF
    var best_seat := 5
    var nearest: Node
    for actor in candidates:
        var distance: float = actor.body.global_position.distance_squared_to(at)
        var seat: int = players[_peer(actor)].seat
        if distance < best or (is_equal_approx(distance, best) and seat < best_seat):
            best = distance
            best_seat = seat
            nearest = actor
    return nearest

func living_bodies_except(actor: Node) -> Array:
    return living_players().filter(func(member): return member != actor and member.mode == "alive").map(func(member): return member.body)

func protect_player(actor: Node, amount: float) -> float:
    if actor.body.oath_left > 0.0:
        amount *= 0.8
    for member in living_players():
        if member == actor or member.selected != 4:
            continue
        if member.barrier_left > 0.0 and (actor.body.global_position + Vector2(0, -40)).distance_to(member.barrier_center) <= member.BARRIER_RADIUS:
            return 0.0
        var state: Dictionary = member._state(actor.body)
        var absorbed := minf(state.shield, amount)
        state.shield -= absorbed
        amount -= absorbed
        if state.shield <= 0.0 and is_instance_valid(state.fx):
            state.fx.queue_free()
            state.fx = null
    return amount

func party_shield(peer: int) -> float:
    if not host:
        return float(actor_shields.get(peer, 0.0))
    var actor: Node = actors.get(peer)
    if not is_instance_valid(actor) or actor.mode not in ["alive", "reviving"] or actor.test_health <= 0.0:
        return 0.0
    var recipient: int = actor.body.get_instance_id()
    var amount := 0.0
    for caster in living_players():
        if caster.selected != 4:
            continue
        var protection: Dictionary = caster.recipient_state.get(recipient, {})
        if float(protection.get("shield_left", 0.0)) > 0.0:
            amount += maxf(0.0, float(protection.shield))
    return amount

func party_rows() -> Array[Dictionary]:
    var rows: Array[Dictionary] = []
    for seat in range(4):
        for peer in players:
            var data: Dictionary = players[peer]
            if seat != data.seat or peer == local_id or not actors.has(peer):
                continue
            var actor: Node = actors[peer]
            var state := "alive" if actor.mode in ["alive", "reviving"] else "dead" if actor.mode == "ghost" else "downed"
            rows.append({"name": data.name, "seat": seat + 1, "health": actor.test_health,
                "max_health": actor.max_health, "state": state, "class": actor.selected, "shield": party_shield(peer)})
    return rows

func _configure_teammate_portraits() -> void:
    var hud: Node = stage.player.get_node("SkillHUD")
    var origins: Array = preload("res://scripts/character_catalog.gd").PORTRAIT_CROP_ORIGINS
    for actor in actors.values():
        var frame := actor.current.sprite_frames.get_frame_texture("idle", 0) as AtlasTexture
        var crop := AtlasTexture.new()
        crop.atlas = frame.atlas
        crop.region = Rect2(frame.region.position + origins[actor.selected], Vector2(32, 32))
        hud.party_portraits[actor.selected] = crop

func _peer(actor: Node) -> int:
    return int(actors.find_key(actor))

func _apply_roster(snapshot: Dictionary) -> void:
    if int(snapshot.get("attempt_id", -1)) != attempt:
        return
    var admitted := {}
    for member in snapshot.get("players", []):
        admitted[member.peer_id] = true
    for peer in actors.keys():
        if not admitted.has(peer):
            _peer_left(peer)

func _peer_left(peer: int) -> void:
    if not actors.has(peer):
        return
    if peer == 1:
        active = false
        if ready_to_play and not finished:
            _halt()
        return
    var actor: Node = actors[peer]
    actors.erase(peer)
    players.erase(peer)
    if actor.is_in_group("wolf_target_actors"):
        actor.remove_from_group("wolf_target_actors")
    if is_instance_valid(encounter):
        encounter.refresh_party_targets(actor)
    if host:
        actor.cancel_skill()
    _remove_departing_effects(peer)
    actor.process_mode = Node.PROCESS_MODE_DISABLED
    actor.queue_free()
    pending_edges.erase(peer)
    input_frames.erase(peer)
    actor_poses.erase(peer)
    actor_shields.erase(peer)
    actor_epoch.erase(peer)
    sent_action.erase(peer)
    downed.erase(peer)
    recoveries.erase(peer)
    revive_target.erase(peer)
    revive_elapsed.erase(peer)
    for rescuer in revive_target.keys():
        if revive_target[rescuer] == peer:
            revive_target.erase(rescuer)
            revive_elapsed.erase(rescuer)
            actors[rescuer].revive_progress = 0.0

func _setup_chat() -> void:
    var chat_layer := CanvasLayer.new()
    chat_layer.name = "PartyChatLayer"
    chat_layer.layer = 8
    add_child(chat_layer)
    party_chat = CHAT_VIEW.new()
    party_chat.name = "PartyChat"
    party_chat.configure(session, true)
    party_chat.set_chat_available(false)
    party_chat.composing_changed.connect(_on_chat_composing_changed)
    chat_layer.add_child(party_chat)
    var hud: Node = player.get_node("SkillHUD")
    hud.cancel_control.visibility_changed.connect(_layout_chat)
    get_viewport().size_changed.connect(_layout_chat)
    _layout_chat()

func _refresh_chat_availability() -> void:
    if is_instance_valid(party_chat):
        party_chat.set_chat_available(active and not menu_open and not in_cinematic)

func _layout_chat() -> void:
    if not is_inside_tree() or not is_instance_valid(stage) or not is_instance_valid(player) or not party_chat.is_inside_tree():
        return
    var hud: Node = player.get_node_or_null("SkillHUD")
    if not is_instance_valid(hud):
        return
    var view := get_viewport().get_visible_rect()
    var safe: Rect2 = hud.viewport_safe_rect(view)
    var controls: Array = hud.bases.values()
    for button in hud.buttons.values():
        controls.append(button.frame)
    if is_instance_valid(hud.latency_label):
        controls.append(hud.latency_label)
    var occupied: Array[Rect2] = []
    for control: Control in controls:
        occupied.append(control.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, control.size))
    if hud.cancel_control.is_visible_in_tree():
        occupied.append(hud.canvas.get_global_transform_with_canvas() * hud._cancel_hit_rect())
    party_chat.apply_layout(safe, occupied)

func _add_name(actor: Node, display_name: String, seat: int) -> void:
    var label := Label.new()
    label.name = "LanPlayerName"
    label.text = display_name
    label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    label.mouse_filter = Control.MOUSE_FILTER_IGNORE
    label.add_theme_font_override("font", ThemeDB.fallback_font)
    label.add_theme_font_size_override("font_size", 23)
    label.add_theme_constant_override("outline_size", 5)
    label.add_theme_color_override("font_outline_color", Color.BLACK)
    label.z_index = 6
    actor.body.add_child(label)
    label.size = label.get_minimum_size()
    label.hide()
    var badge := BADGES.create(seat, "P%d" % seat, 13)
    badge.position = Vector2(-NAME_BADGE_WIDTH - NAME_BADGE_GAP, 2.0)
    badge.size = Vector2(NAME_BADGE_WIDTH, label.size.y - 4.0)
    label.add_child(badge)

func update_party_presentation() -> void:
    if not is_instance_valid(player):
        return
    var view_offset := Vector2(0, -40)
    var viewer: Vector2 = player.body.global_position + view_offset
    var cinematic_view: bool = stage.cinematic_camera
    for actor in actors.values():
        var name_label := actor.body.get_node("LanPlayerName") as Label
        var indicator := actor.body.get_node("LanReviveIndicator") as Label
        var sprite: AnimatedSprite2D = actor.current
        var seen: bool = actor == player or cinematic_view or PERCEPTION.sees(
            stage, viewer, actor.body.global_position + view_offset)
        if actor != player:
            actor.body.visibility_layer = int(actor.body.get_meta("lan_avatar_layer", 1)) if seen else 0
            actor.body.get_node("CharacterLight").enabled = seen
        var tag_visible := seen and not cinematic_view and not finished
        indicator.visibility_layer = 1 if tag_visible else 0
        name_label.visible = tag_visible and sprite.is_visible_in_tree()
        name_label.modulate.a = sprite.modulate.a * sprite.self_modulate.a
        var centered_x := sprite.position.x - (name_label.size.x - NAME_BADGE_WIDTH - NAME_BADGE_GAP) * 0.5
        name_label.position = Vector2(centered_x, sprite.position.y - 80.0)
        indicator.position.y = name_label.position.y - indicator.size.y + 5.0

func _on_overlay_changed(open: bool) -> void:
    menu_open = open
    _refresh_chat_availability()
    if open:
        player._clear_local_aim()
        player.get_node("SkillHUD").cancel_pointer_inputs()

func queue_cancel(slot: int = -1) -> void:
    if pending_cancel != CHAT_INPUT_RESET:
        pending_cancel = slot

func gameplay_input_blocked() -> bool:
    return menu_open or in_cinematic or chat_composing

func _on_chat_composing_changed(open: bool) -> void:
    chat_composing = open
    if open:
        if is_instance_valid(player):
            _release_touch_inputs()
            _clear_chat_aim(player)
        pending_cancel = CHAT_INPUT_RESET
    else:
        for i in range(ACTIONS.size()):
            var action: String = ACTIONS[i]
            if Input.is_action_pressed(action) or Input.is_action_just_pressed(action) or Input.is_action_just_released(action):
                chat_release_required |= 1 << i

func _clear_chat_aim(actor: Node) -> void:
    actor.set_attack_aim(Vector2.ZERO)
    actor.set_pointer_aim(Vector2.ZERO)
    actor.dash_pointer_direction = 0.0
    if actor.has_method("set_skill_aim"):
        for slot in range(4):
            actor.set_skill_aim(slot, Vector2.ZERO, Vector2.ZERO)
    actor._clear_local_aim()

func set_cinematic_active(value: bool) -> void:
    in_cinematic = value
    _refresh_chat_availability()
    if value and is_instance_valid(player):
        player._clear_local_aim()
    if host:
        for actor in actors.values():
            actor.process_mode = Node.PROCESS_MODE_DISABLED if value or finished else Node.PROCESS_MODE_INHERIT
            actor.lan_pressed.clear()
            actor.lan_released.clear()
            actor.lan_controls.clear()
    if pending_cancel != CHAT_INPUT_RESET:
        pending_cancel = -2

func _physics_process(delta: float) -> void:
    if not active or finished:
        return
    if not host and (not multiplayer.has_multiplayer_peer() or
        multiplayer.multiplayer_peer.get_connection_status() != MultiplayerPeer.CONNECTION_CONNECTED):
        return
    _sample_local_input(delta)
    if not host:
        return
    if not in_cinematic:
        for peer in actors:
            _apply_controls(peer)
        _step_party(delta)
    snapshot_elapsed += delta
    if snapshot_elapsed >= INTERVAL:
        snapshot_elapsed = fmod(snapshot_elapsed, INTERVAL)
        _send_snapshot()

func _sample_local_input(delta: float) -> void:
    var held := 0
    var pressed := 0
    var released := 0
    var strength := Vector2.ZERO
    if pending_cancel == CHAT_INPUT_RESET:
        # Keep the interrupted cast in the reliable reset even if neutral motion arrives first.
        for action in CAST_ACTIONS:
            released |= last_held & (1 << ACTIONS.find(action))
        last_held = 0
    elif not gameplay_input_blocked():
        for i in range(ACTIONS.size()):
            var action: String = ACTIONS[i]
            var bit := 1 << i
            if chat_release_required & bit:
                if not Input.is_action_pressed(action):
                    chat_release_required &= ~bit
                continue
            if Input.is_action_pressed(action):
                held |= bit
            if Input.is_action_just_pressed(action):
                pressed |= bit
            if Input.is_action_just_released(action):
                released |= bit
        strength = Vector2(Input.get_action_strength("qa_left") if held & 1 else 0.0,
            Input.get_action_strength("qa_right") if held & 2 else 0.0)
    pressed |= held & ~last_held
    released |= last_held & ~held
    last_held = held
    input_elapsed += delta
    var edge := pressed != 0 or released != 0 or pending_cancel != -2
    if not host and not edge and input_elapsed < INTERVAL:
        return
    input_elapsed = 0.0
    outgoing_sequence += 1
    var actor: Node = stage.player
    var pointer: Vector2 = actor.pointer_aim if "pointer_aim" in actor else Vector2.ZERO
    var attack_aim: Vector2 = actor.attack_pointer_aim
    if released & (1 << ACTIONS.find("qa_attack")) and "bow_release_aim" in actor:
        attack_aim = actor.bow_release_aim
        if not host:
            actor.bow_release_aim = Vector2.ZERO
    var aim := PackedVector2Array([attack_aim, pointer, Vector2(actor.dash_pointer_direction, 0)])
    if "skill_aim" in actor and not chat_composing and pending_cancel != CHAT_INPUT_RESET:
        for i in range(4):
            aim.append(actor.skill_aim[i])
            aim.append(actor.skill_world[i])
    if host:
        _receive_controls(local_id, outgoing_sequence, held, strength, aim, pressed, released, pending_cancel)
    elif edge:
        _input_edge.rpc_id(1, attempt, outgoing_sequence, held, strength, aim, pressed, released, pending_cancel)
    else:
        _input_motion.rpc_id(1, attempt, outgoing_sequence, held, strength, aim)
    pending_cancel = -2

func _update_guest_aim(delta: float) -> void:
    var actor: Node = stage.player
    for action in ["qa_aim_left", "qa_aim_right", "qa_aim_up", "qa_aim_down"]:
        var held := last_held & (1 << ACTIONS.find(action))
        actor.lan_controls[action] = Input.get_action_strength(action) if held and not gameplay_input_blocked() else 0.0
    if actor.has_method("_update_camera_and_pointer"):
        actor._update_camera_and_pointer(delta)
    else:
        actor._update_camera()
        actor._update_aim_pointer()

@rpc("any_peer", "call_remote", "unreliable_ordered", 1)
func _input_motion(id: int, sequence: int, held: int, strength: Vector2, aim: PackedVector2Array) -> void:
    if host and active and id == attempt:
        _receive_controls(multiplayer.get_remote_sender_id(), sequence, held, strength, aim, 0, 0, -2)

@rpc("any_peer", "call_remote", "reliable", 2)
func _input_edge(id: int, sequence: int, held: int, strength: Vector2, aim: PackedVector2Array, pressed: int, released: int, cancel: int) -> void:
    if host and active and id == attempt:
        _receive_controls(multiplayer.get_remote_sender_id(), sequence, held, strength, aim, pressed, released, cancel)

func _receive_controls(peer: int, sequence: int, held: int, strength: Vector2, aim: PackedVector2Array, pressed: int, released: int, cancel: int) -> void:
    if not actors.has(peer) or not strength.is_finite() or aim.size() not in [3, 11]:
        return
    for point in aim:
        if not point.is_finite():
            return
    var all_actions := (1 << ACTIONS.size()) - 1
    if held < 0 or held > all_actions or pressed < 0 or pressed > all_actions or released < 0 or released > all_actions or cancel < CHAT_INPUT_RESET or cancel > 3:
        return
    var frame: Dictionary = input_frames.get(peer, {})
    if sequence > int(frame.get("sequence", 0)):
        input_frames[peer] = {"sequence": sequence, "held": held, "axis": strength.clamp(Vector2.ZERO, Vector2.ONE), "aim": aim, "time": Time.get_ticks_msec(), "edge": int(frame.get("edge", 0))}
    if pressed or released or cancel != -2:
        frame = input_frames.get(peer, {})
        if sequence <= int(frame.get("edge", 0)):
            return
        if cancel == CHAT_INPUT_RESET:
            pending_edges[peer].clear()
        elif pending_edges[peer].size() >= 24:
            return
        frame.edge = sequence
        pending_edges[peer].append([held, strength.clamp(Vector2.ZERO, Vector2.ONE), aim, pressed, released, cancel])

func _apply_controls(peer: int) -> void:
    var actor: Node = actors[peer]
    var frame: Dictionary = input_frames.get(peer, {})
    var reset_pending: bool = not pending_edges[peer].is_empty() and pending_edges[peer][0][5] == CHAT_INPUT_RESET
    var cast_held: bool = reset_pending and CAST_ACTIONS.any(func(action: String): return actor.lan_controls.has(action))
    actor.lan_controls.clear()
    actor.lan_pressed.clear()
    actor.lan_released.clear()
    if reset_pending:
        var reset: Array = pending_edges[peer].pop_front()
        if cast_held or int(reset[4]) != 0 or actor.transition in ["bow_draw", "bow_hold"]:
            actor.cancel_skill()
        _clear_chat_aim(actor)
        return
    if frame.is_empty() or Time.get_ticks_msec() - int(frame.time) > STALE_INPUT_MSEC:
        pending_edges[peer].clear()
        if not frame.is_empty():
            actor.cancel_skill()
            input_frames.erase(peer)
        return
    var edge: Array = pending_edges[peer].pop_front() if not pending_edges[peer].is_empty() else []
    var held: int = frame.held if edge.is_empty() else edge[0]
    var aim: PackedVector2Array = frame.aim if edge.is_empty() else edge[2]
    var strength: Vector2 = frame.axis if edge.is_empty() else edge[1]
    var attack_bit := 1 << ACTIONS.find("qa_attack")
    if peer != local_id and "bow_release_aim" in actor and actor.transition in ["bow_draw", "bow_hold"]:
        if not (held & attack_bit) and (edge.is_empty() or not (int(edge[4]) & attack_bit)):
            # A motion frame can overtake the reliable bow release.
            held |= attack_bit
            aim = aim.duplicate()
            aim[0] = actor.bow_aim
    for i in range(ACTIONS.size()):
        var bit := 1 << i
        var action: String = ACTIONS[i]
        if held & bit:
            actor.lan_controls[action] = strength[i] if i < 2 else 1.0
        if not edge.is_empty():
            if int(edge[3]) & bit:
                actor.lan_pressed[action] = true
            if int(edge[4]) & bit:
                actor.lan_released[action] = true
    if peer != local_id:
        actor.set_attack_aim(aim[0].limit_length(1.0))
        if actor.lan_released.has("qa_attack") and "bow_release_aim" in actor:
            actor.bow_release_aim = aim[0].limit_length(1.0)
        actor.set_pointer_aim(aim[1].limit_length(512.0))
        actor.dash_pointer_direction = clampf(aim[2].x, -1.0, 1.0)
        if aim.size() == 11 and actor.has_method("set_skill_aim"):
            for slot in range(4):
                var origin: Vector2 = actor.body.global_position + Vector2(0, -40)
                var world := aim[4 + slot * 2]
                if world != Vector2.ZERO:
                    world = origin + (world - origin).limit_length(2048.0)
                actor.set_skill_aim(slot, aim[3 + slot * 2].limit_length(512.0), world)
    if not edge.is_empty():
        if edge[5] == -1:
            actor.cancel_skill()
        elif int(edge[5]) >= 0:
            actor.cancel_skill_gesture(int(edge[5]))

func _add_revive_indicator(actor: Node) -> void:
    var label := Label.new()
    label.name = "LanReviveIndicator"
    label.position = Vector2(-48, -175)
    label.size = Vector2(96, 48)
    label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    label.mouse_filter = Control.MOUSE_FILTER_IGNORE
    label.add_theme_constant_override("outline_size", 3)
    label.add_theme_color_override("font_outline_color", Color.BLACK)
    label.hide()
    actor.body.add_child(label)

func _revive_candidate(actor: Node) -> Node:
    if actor.mode != "alive" or actor.test_health <= 0.0:
        return null
    var candidates: Array = []
    for peer in actors:
        var target: Node = actors[peer]
        if target.mode == "downed" and recoveries.get(peer, 0) > 0 and actor.body.global_position.distance_to(target.body.global_position) <= REVIVE_RANGE:
            candidates.append(target)
    return _nearest(candidates, actor.body.global_position)

func can_revive(actor: Node) -> bool:
    return is_instance_valid(_revive_candidate(actor))

func _step_party(delta: float) -> void:
    for peer in actors:
        var actor: Node = actors[peer]
        actor.body.oath_left = maxf(0.0, actor.body.oath_left - delta)
        if actor.body.oath_left <= 0.0 and is_instance_valid(actor.body.oath_fx):
            actor.body.oath_fx.queue_free()
            actor.body.oath_fx = null
        if actor.test_health <= 0.0 and actor.mode == "alive":
            _begin_down(peer, actor)
        if downed.has(peer):
            downed[peer] = maxf(0.0, float(downed[peer]) - delta)
            if downed[peer] <= 0.0:
                _make_ghost(peer)
    for peer in actors:
        _step_revive(peer, delta)
    for peer in downed:
        _refresh_revive_indicator(peer, _revive_progress_for(local_id) if peer == local_id else 0.0)

func _revive_progress_for(peer: int) -> float:
    var progress := 0.0
    for rescuer in revive_target:
        if revive_target[rescuer] == peer:
            progress = maxf(progress, actors[rescuer].revive_progress)
    return progress

func _refresh_revive_indicator(peer: int, progress: float) -> void:
    if not actors.has(peer):
        return
    var indicator := actors[peer].body.get_node("LanReviveIndicator") as Label
    indicator.visible = downed.has(peer)
    if indicator.visible:
        var action := "%d%%" % floori(progress * 100.0) if progress > 0.0 else "Revive"
        indicator.text = "%s\n%ds  ▼" % [action, ceili(downed[peer])]

func _begin_down(peer: int, actor: Node) -> void:
    actor.cancel_skill()
    if not actor.request_down():
        actor.mode = "downing"
        actor.transition = "down"
        actor.body.velocity.x = 0.0
        actor.current.play("down")
    if recoveries[peer] <= 0:
        _make_ghost(peer)
        return
    downed[peer] = DOWN_SECONDS
    actor.body.get_node("LanReviveIndicator").show()

func _make_ghost(peer: int) -> void:
    var actor: Node = actors[peer]
    actor.mode = "ghost"
    actor.transition = "ghost_float"
    actor.current.play("ghost_float")
    actor.body.get_node("LanReviveIndicator").hide()
    downed.erase(peer)

func _step_revive(peer: int, delta: float) -> void:
    var actor: Node = actors[peer]
    var candidate := _revive_candidate(actor)
    if not is_instance_valid(candidate) or not actor._control_pressed("qa_ally_revive") or actor._control_pressed("qa_attack") or actor._control_pressed("qa_jump") or absf(actor._control_axis("qa_left", "qa_right")) > 0.1 or not actor.transition.is_empty():
        revive_target.erase(peer)
        revive_elapsed.erase(peer)
        actor.revive_progress = 0.0
        return
    var recipient := _peer(candidate)
    if int(revive_target.get(peer, -1)) != recipient:
        revive_target[peer] = recipient
        revive_elapsed[peer] = 0.0
    revive_elapsed[peer] += delta
    actor.revive_progress = minf(1.0, revive_elapsed[peer] / REVIVE_SECONDS)
    if revive_elapsed[peer] >= REVIVE_SECONDS:
        _recover(recipient)
        revive_target.erase(peer)
        revive_elapsed.erase(peer)
        actor.revive_progress = 0.0

func recover_ghosts() -> void:
    for peer in actors:
        if actors[peer].mode == "ghost" and recoveries[peer] > 0:
            _recover(peer)

func _recover(peer: int) -> void:
    var actor: Node = actors[peer]
    if recoveries[peer] <= 0 or actor.mode not in ["downed", "ghost"]:
        return
    recoveries[peer] -= 1
    downed.erase(peer)
    actor.body.get_node("LanReviveIndicator").hide()
    actor.mode = "downed"
    actor.test_health = actor.max_health * 0.25
    actor.request_revive()

func _register_monster(manager: Node2D, species: int) -> void:
    var id := 1 if species == MONSTER_CATALOG.LESHEN_INDEX else next_mob_id
    if species != MONSTER_CATALOG.LESHEN_INDEX:
        next_mob_id += 1
    var actor: Node2D = manager.monster_owner
    mobs[id] = actor
    if species != MONSTER_CATALOG.LESHEN_INDEX:
        _monster_added.rpc(attempt, id, species, actor.global_position)
    actor.tree_exiting.connect(func():
        mobs.erase(id)
        if active and not finished and is_inside_tree() and not stage.is_queued_for_deletion():
            _monster_removed.rpc(attempt, id), CONNECT_ONE_SHOT)

@rpc("authority", "call_remote", "reliable", 2)
func _monster_added(id: int, entity: int, species: int, at: Vector2) -> void:
    if id == attempt and not host:
        _spawn_replica(entity, species, at)

@rpc("authority", "call_remote", "reliable", 2)
func _monster_removed(id: int, entity: int) -> void:
    if id != attempt or host:
        return
    if mobs.has(entity):
        mobs[entity].get_parent().queue_free()
        mobs.erase(entity)
    mob_positions.erase(entity)
    incoming_mobs.erase(entity)

func _spawn_replica(id: int, species: int, at: Vector2) -> void:
    var manager := MONSTERS.new()
    manager.stage_world = stage
    manager.process_mode = Node.PROCESS_MODE_DISABLED
    stage.add_child(manager)
    manager.spawn(species, stage.player, false, at, species == MONSTER_CATALOG.LESHEN_INDEX, stage.get_scenario())
    var replica: Node2D = manager.monster_owner
    if not is_instance_valid(replica):
        manager.queue_free()
        return
    replica.collision_layer = 0
    replica.collision_mask = 0
    replica.sprite.pause()
    replica.sprite.set_meta("lan_replica", true)
    mobs[id] = replica
    mob_positions[id] = at
    if species == MONSTER_CATALOG.LESHEN_INDEX:
        replica.self_modulate = Color(0.4, 0.4, 0.4)
        stage.set_meta("perception_extra_target", weakref(replica))
    if incoming_mobs.has(id):
        _apply_monster(incoming_mobs[id])
        incoming_mobs.erase(id)

func _send_cinematic(shot: String) -> void:
    if active:
        _remote_cinematic.rpc(attempt, shot)

@rpc("authority", "call_remote", "reliable", 2)
func _remote_cinematic(id: int, shot: String) -> void:
    if id != attempt or host or not mobs.has(1) or finished:
        return
    if shot.begins_with("end_"):
        cinematic.end(_restore_encounter_panel)
    else:
        if shot == "death":
            cinematic.fade_battle(false)
        cinematic.begin(mobs[1], shot == "death", func(): pass)

func _send_wave_cue(wave_index: int, cue: int) -> void:
    if active:
        _remote_wave_cue.rpc(attempt, wave_index, cue)

@rpc("authority", "call_remote", "reliable", 2)
func _remote_wave_cue(id: int, wave_index: int, cue: int) -> void:
    if id != attempt or host or finished or not active:
        return
    match cue:
        ENCOUNTER.WaveCue.STARTED:
            cinematic.play_wave_started(wave_index)
        ENCOUNTER.WaveCue.CLEARED:
            cinematic.play_wave_cleared(wave_index)
        ENCOUNTER.WaveCue.PURSUIT:
            cinematic.play_wave_pursuit(wave_index)

func _finish(cleared: bool, error: String) -> void:
    if finished:
        return
    _send_snapshot(cleared)
    _halt(cleared)
    _remote_end.rpc(attempt, cleared)
    match_finished.emit({"cleared": cleared, "message": error})

@rpc("authority", "call_remote", "reliable", 2)
func _remote_end(id: int, cleared := false) -> void:
    if id == attempt and not host:
        _halt(cleared)

func _halt(keep_wave_end := false) -> void:
    finished = true
    active = false
    actor_poses.clear()
    actor_shields.clear()
    received_status.clear()
    state = State.FINISHED
    stage.set_meta("stage_encounter_ended", true)
    _refresh_chat_availability()
    if is_instance_valid(effects):
        for child in effects.get_children():
            child.queue_free()
        effect_replicas.clear()
    for light in get_children():
        if light is PointLight2D:
            light.queue_free()
    cinematic.stop(keep_wave_end)
    update_party_presentation()
    player._clear_local_aim()
    _release_touch_inputs()
    for actor in actors.values():
        actor.process_mode = Node.PROCESS_MODE_DISABLED
    for visual in ["InGameOverlay", "SkillHUD", "EncounterQA"]:
        var layer := stage.player.get_node(visual) as CanvasLayer
        layer.hide()
        layer.process_mode = Node.PROCESS_MODE_DISABLED

func _release_touch_inputs() -> void:
    if is_instance_valid(stage) and is_instance_valid(stage.player):
        var hud: Node = stage.player.get_node_or_null("SkillHUD")
        if is_instance_valid(hud) and hud.is_inside_tree() and hud.is_node_ready():
            hud.cancel_pointer_inputs()

func _exit_tree() -> void:
    _release_touch_inputs()

func _send_snapshot(force_actor_actions := false) -> void:
    if not host or multiplayer.get_peers().is_empty():
        return
    render_epoch += 1
    var host_time := float(Engine.get_physics_frames()) / Engine.physics_ticks_per_second
    for peer in actors:
        var actor: Node = actors[peer]
        var sprite: AnimatedSprite2D = actor.current
        if peer in multiplayer.get_peers():
            _remote_skill_state.rpc_id(peer, attempt, render_epoch, _owner_skill_state(peer, actor))
        var update := [peer, actor.body.global_position, sprite.animation, sprite.frame, sprite.frame_progress, actor.facing,
            actor.mode, actor.transition, actor.test_health, downed.get(peer, 0.0), recoveries[peer], sprite.modulate,
            host_time, party_shield(peer), actor.pose_discontinuity]
        _actor_state.rpc(attempt, render_epoch, update)
        var action_key := [actor.mode, actor.transition, sprite.animation, actor.pose_discontinuity]
        if force_actor_actions or sent_action.get(peer, []) != action_key:
            sent_action[peer] = action_key
            _actor_action.rpc(attempt, render_epoch, update)
    for entity in mobs:
        var mob: Node2D = mobs[entity]
        var sprite: AnimatedSprite2D = mob.sprite
        var strength := 0.0
        if sprite.material is ShaderMaterial:
            var parameter: Variant = sprite.material.get_shader_parameter("strength")
            if parameter is float:
                strength = parameter
        var update := [entity, mob.global_position, sprite.animation, sprite.frame, sprite.frame_progress, sprite.flip_h,
            sprite.self_modulate, mob.self_modulate, mob.alive, mob.appearance_locked, mob.health, strength, sprite.position, sprite.scale]
        _monster_state.rpc(attempt, update)
    var panel := encounter.panel as CanvasLayer
    if encounter.state != encounter.State.FINISHED:
        if panel.stage_boss:
            panel_payload = [true, encounter.remaining(), encounter.pursuit_seconds(), encounter.pursuit_active, encounter.wave_seconds()]
        else:
            panel_payload = [false, panel.wave_caption, panel.hp_text.text, int(panel.hp.max_value), int(panel.hp.value),
                encounter.pursuit_seconds(), encounter.pursuit_active, encounter.wave_seconds()]
        _panel_state.rpc(attempt, panel_payload, encounter.state)
    _send_effects()

@rpc("authority", "call_remote", "unreliable_ordered", 3)
func _actor_state(id: int, epoch: int, data: Array) -> void:
    if id != attempt or host or finished or not actors.has(data[0]) or epoch <= int(actor_epoch.get(data[0], 0)):
        return
    actor_epoch[data[0]] = epoch
    var actor: Node = actors[data[0]]
    var sprite: AnimatedSprite2D = actor.current
    if data[0] == local_id and actor.test_health > float(data[8]):
        actor._flash_personal_damage()
    var peer: int = data[0]
    if not actor_poses.has(peer):
        actor_poses[peer] = ACTOR_POSE_BUFFER.new(0.075 if peer == local_id else 0.1)
    var discontinuity := int(data[14]) if data.size() > 14 else 0
    actor_poses[peer].push(data[12], data[1], data[2], data[3] + data[4], data[5], discontinuity)
    actor.facing = data[5]
    actor.mode = data[6]
    actor.transition = data[7]
    actor.test_health = data[8]
    actor_shields[peer] = data[13]
    recoveries[data[0]] = data[10]
    sprite.modulate = data[11]
    var seconds: float = data[9]
    if seconds > 0.0:
        downed[data[0]] = seconds
    else:
        downed.erase(data[0])
    _refresh_revive_indicator(data[0], incoming_revive_progress if data[0] == local_id else 0.0)

@rpc("authority", "call_remote", "reliable", 2)
func _actor_action(id: int, epoch: int, data: Array) -> void:
    _actor_state(id, epoch, data)

@rpc("authority", "call_remote", "unreliable_ordered", 3)
func _monster_state(id: int, data: Array) -> void:
    if id != attempt or host or finished:
        return
    if mobs.has(data[0]):
        _apply_monster(data)
    elif incoming_mobs.size() < 32:
        incoming_mobs[data[0]] = data

func _apply_monster(data: Array) -> void:
    var actor: Node2D = mobs[data[0]]
    var sprite: AnimatedSprite2D = actor.sprite
    if actor.health > float(data[10]):
        preload("res://scripts/damage_flash.gd").flash(sprite)
    if sprite.sprite_frames.has_animation(data[2]):
        sprite.animation = data[2]
        sprite.set_frame_and_progress(data[3], data[4])
    mob_positions[data[0]] = data[1]
    sprite.flip_h = data[5]
    if actor.has_method("_update_damage_area"):
        var facing := -1 if sprite.flip_h else 1
        if actor.facing != facing:
            actor.facing = facing
            actor._update_damage_area()
    sprite.position = data[12]
    sprite.scale = data[13]
    sprite.self_modulate = data[6]
    actor.self_modulate = data[7]
    actor.alive = data[8]
    actor.appearance_locked = data[9]
    actor.health = data[10]
    if float(data[11]) > 0.0:
        sprite.modulate = Color.WHITE * (1.0 + float(data[11]))
        sprite.modulate.a = 1.0
    else:
        sprite.modulate = Color.WHITE
    if actor.alive and not actor.appearance_locked:
        actor.add_to_group("rogue_test_enemies")
    else:
        actor.remove_from_group("rogue_test_enemies")

@rpc("authority", "call_remote", "unreliable_ordered", 3)
func _panel_state(id: int, data: Array, encounter_state: int) -> void:
    if id == attempt and not host and not finished:
        state = encounter_state
        panel_payload = data
        if not in_cinematic:
            _render_panel(data)

func _restore_encounter_panel() -> void:
    if not active or finished or panel_payload.is_empty():
        return
    if panel_payload[0] and not is_instance_valid(mobs.get(1)):
        return
    _render_panel(panel_payload)
    player.get_node("EncounterQA").prepare_presentation()

func _render_panel(data: Array) -> void:
    var panel := stage.player.get_node("EncounterQA") as CanvasLayer
    if data[0]:
        var boss: Node = mobs.get(1)
        if not is_instance_valid(boss):
            return
        var first_boss_update: bool = not panel.stage_boss
        panel.show_stage_boss(boss, data[1], data[2], data[3], data[4] if data.size() > 4 else -1)
        if first_boss_update and active:
            panel.prepare_presentation()
    else:
        panel.show_stage_wave(data[1], data[2], data[3], data[4], data[5], data[6], data[7] if data.size() > 7 else -1)

func _process(delta: float) -> void:
    if not ready_to_play or host or finished:
        return
    var weight := 1.0 - exp(-25.0 * delta)
    _render_actor_poses(delta)
    for entity in mob_positions:
        if mobs.has(entity):
            var actor: Node2D = mobs[entity]
            actor.global_position = actor.global_position.lerp(mob_positions[entity], weight)
    for effect in effect_replicas.values():
        var visual: Node2D = effect.node
        visual.global_position = visual.global_position.lerp(effect.at, weight)
        if effect.attached_body:
            var body := effect.attached_body.get_ref() as CanvasItem
            visual.visibility_layer = body.visibility_layer if is_instance_valid(body) else 0
    if revealed and not in_cinematic:
        var actor: Node = stage.player
        var pan: Vector2 = actor.get_meta("stage_camera_pan", Vector2.ZERO)
        var pan_target: Vector2 = actor.get_meta("stage_camera_pan_target", Vector2.ZERO)
        pan = pan.lerp(pan_target, 1.0 - exp(-8.0 * delta))
        actor.set_meta("stage_camera_pan", pan)
        if active:
            _update_guest_aim(delta)

func _render_actor_poses(delta: float) -> void:
    for peer in actor_poses:
        var actor: Node = actors.get(peer)
        if not is_instance_valid(actor):
            continue
        var sprite: AnimatedSprite2D = actor.current
        var pose: Array = actor_poses[peer].advance(delta, sprite.sprite_frames)
        actor.body.global_position = pose[0]
        if sprite.sprite_frames.has_animation(pose[1]):
            if sprite.animation != pose[1]:
                sprite.animation = pose[1]
            var phase: float = pose[2]
            sprite.set_frame_and_progress(floori(phase), fposmod(phase, 1.0))
        sprite.flip_h = pose[3] < 0

func local_status_effects(actor: Node) -> Dictionary:
    return PLAYER_STATUS.collect(actor, actors.values()) if host else received_status

func _owner_skill_state(peer: int, actor: Node) -> Array:
    var status := {"oath_left": actor.body.oath_left}
    for field in HUD_FIELDS:
        if field in actor:
            status[field] = actor.get(field)
    if actor.selected == 4:
        var priest_state: Dictionary = actor._state(actor.body)
        for field in ["shield", "shield_left", "focus", "focus_left", "stacks"]:
            status[field] = priest_state[field]
    return [actor.skill_cooldowns, actor.dash_cooldown_remaining(), actor.revive_progress, _revive_progress_for(peer), status,
        PLAYER_STATUS.collect(actor, actors.values())]

@rpc("authority", "call_remote", "unreliable_ordered", 3)
func _remote_skill_state(id: int, epoch: int, data: Array) -> void:
    if id != attempt or host or finished or epoch <= owner_state_epoch:
        return
    owner_state_epoch = epoch
    var actor: Node = player
    actor.skill_cooldowns.assign(data[0])
    actor.lan_dash_cooldown = data[1]
    actor.revive_progress = data[2]
    incoming_revive_progress = data[3]
    received_status = data[5]
    _refresh_revive_indicator(local_id, incoming_revive_progress)
    for field in data[4]:
        if field == "oath_left":
            actor.body.oath_left = data[4][field]
        elif field in HUD_FIELDS:
            actor.set(field, data[4][field])
        elif actor.selected == 4:
            actor._state(actor.body)[field] = data[4][field]

func _bind_skill_feedback(peer: int, actor: Node) -> void:
    actor.skill_progress_started.connect(func(icon: String, action: String): _send_skill_feedback(peer, ["start", icon, action]))
    actor.skill_progress_changed.connect(func(progress: float): _send_skill_feedback(peer, ["progress", progress]))
    actor.skill_progress_finished.connect(func(progress: float, completed: bool): _send_skill_feedback(peer, ["finish", progress, completed]))

func _send_skill_feedback(peer: int, data: Array) -> void:
    if not active or peer == local_id or not actors.has(peer) or peer not in multiplayer.get_peers():
        return
    if data[0] == "progress":
        _remote_skill_progress.rpc_id(peer, attempt, data[1])
    else:
        _remote_skill_feedback.rpc_id(peer, attempt, data)

@rpc("authority", "call_remote", "reliable", 2)
func _remote_skill_feedback(id: int, data: Array) -> void:
    if id != attempt or host or finished:
        return
    if data[0] == "start":
        stage.player.skill_progress_started.emit(data[1], data[2])
    elif data[0] == "finish":
        stage.player.skill_progress_finished.emit(data[1], data[2])

@rpc("authority", "call_remote", "unreliable_ordered", 3)
func _remote_skill_progress(id: int, progress: float) -> void:
    if id == attempt and not host and not finished:
        stage.player.skill_progress_changed.emit(progress)

func _track_visual(node: Node) -> void:
    if not active or multiplayer.get_peers().is_empty() or is_ancestor_of(node) or not stage.is_ancestor_of(node):
        return
    var parent := node.get_parent()
    while parent != stage:
        if parent is CanvasLayer: return
        parent = parent.get_parent()
    if (node.has_meta("terrain_skill_action") or node is AnimatedSprite2D or node is Sprite2D or node is Line2D) and node.name != &"DamageFlash":
        queued_visuals.append(weakref(node))
    elif node is AudioStreamPlayer2D or node is AudioStreamPlayer:
        queued_sounds.append(weakref(node))

func _visual_appearance(node: Node2D) -> Array:
    if node is Line2D:
        return ["", node.points, node.global_scale, node.global_rotation, node.width, node.default_color, node.modulate, node.z_index, node.visible,
            node.get_meta("lan_beam_tile", -1)]
    if not (node is AnimatedSprite2D or node is Sprite2D):
        return []
    var texture: Texture2D
    var extra := Rect2()
    if node is AnimatedSprite2D:
        if not node.sprite_frames or not node.sprite_frames.has_animation(node.animation):
            return []
        texture = node.sprite_frames.get_frame_texture(node.animation, node.frame)
    else:
        texture = node.texture
        extra = node.region_rect if node.region_enabled else Rect2()
    if texture is AtlasTexture:
        extra = texture.region
        texture = texture.atlas
    if not texture or not texture.resource_path.begins_with("res://"):
        return []
    var alpha := node.modulate * node.self_modulate
    return [texture.resource_path, extra, node.global_scale, node.global_rotation, node.flip_h, node.flip_v,
        node.offset, node.centered, alpha, clampi(node.z_index, -1, 10), node.visible]

func _effect_owner(node: Node) -> int:
    if node.has_meta("lan_effect_owner"):
        return int(node.get_meta("lan_effect_owner"))
    var cursor := node.get_parent()
    while is_instance_valid(cursor) and cursor != stage:
        if actors.values().has(cursor):
            return _peer(cursor)
        cursor = cursor.get_parent()
    return 0

func _effect_attachment_peer(node: Node2D) -> int:
    if node.top_level:
        return 0
    for peer in actors:
        if actors[peer].body.is_ancestor_of(node):
            return peer
    return 0

func _remove_departing_effects(peer: int) -> void:
    for reference in queued_visuals:
        var pending = reference.get_ref()
        if is_instance_valid(pending) and _effect_owner(pending) == peer:
            pending.queue_free()
    for entry in effect_sources.values():
        var source = entry.source.get_ref()
        if entry.owner == peer and is_instance_valid(source):
            source.queue_free()
    for key in effect_replicas.keys():
        if effect_replicas[key].owner == peer:
            _effect_removed(attempt, key)
    if is_instance_valid(effects):
        for child in effects.get_children():
            if child.get_meta("lan_effect_owner", 0) == peer:
                child.queue_free()

func _send_effects() -> void:
    for reference in queued_visuals:
        var node := reference.get_ref() as Node2D
        if not is_instance_valid(node) or node.is_queued_for_deletion() or not node.is_inside_tree():
            continue
        var primary := false
        for mob in mobs.values():
            if mob.sprite == node:
                primary = true
                break
        if primary:
            continue
        var appearance := _visual_appearance(node)
        var action: String = node.get_meta("terrain_skill_action", "")
        if appearance.is_empty() and action.is_empty():
            continue
        var owner_peer := _effect_owner(node)
        if owner_peer != 0 and not actors.has(owner_peer):
            continue
        var key := next_effect_id
        next_effect_id += 1
        effect_sources[key] = {"source": reference, "owner": owner_peer}
        var light := [action, node.get_meta("terrain_skill_class", "")]
        var perception := -1
        if node.has_meta("projectile_visibility_observer"):
            perception = int(node.get_meta("projectile_visibility_contact", false))
        else:
            var attached_peer := _effect_attachment_peer(node)
            if attached_peer != 0:
                perception = ATTACHED_EFFECT_VIEW_BASE + attached_peer
                node.set_meta("lan_perception_body", weakref(actors[attached_peer].body))
        _effect_added.rpc(attempt, key, owner_peer, node.global_position, appearance, perception, light, node.get_meta("terrain_light_offset", Vector2.ZERO))
    queued_visuals.clear()
    for reference in queued_sounds:
        var audio = reference.get_ref()
        if not is_instance_valid(audio) or not audio.playing or not audio.stream or not audio.stream.resource_path.begins_with("res://"):
            continue
        if not (audio is AudioStreamPlayer2D or audio.has_meta("world_position")):
            continue
        var owner_peer := _effect_owner(audio)
        if owner_peer != 0 and not actors.has(owner_peer):
            continue
        var at: Vector2 = audio.global_position if audio is AudioStreamPlayer2D else audio.get_meta("world_position")
        var gain: float = audio.volume_db if audio is AudioStreamPlayer2D else -6.0
        _effect_sound.rpc(attempt, owner_peer, audio.stream.resource_path, at, gain, audio.pitch_scale, audio.bus)
    queued_sounds.clear()
    for key in effect_sources.keys():
        var node := effect_sources[key].source.get_ref() as Node2D
        if not is_instance_valid(node) or node.is_queued_for_deletion() or not node.is_inside_tree():
            effect_sources.erase(key)
            _effect_removed.rpc(attempt, key)
            continue
        _effect_state.rpc(attempt, key, node.global_position, _visual_appearance(node), node.get_meta("terrain_light_offset", Vector2.ZERO))

@rpc("authority", "call_remote", "reliable", 2)
func _effect_added(id: int, entity: int, owner_peer: int, at: Vector2, appearance: Array, perception: int, light: Array, light_offset: Vector2) -> void:
    if id != attempt or host or finished or (owner_peer != 0 and not actors.has(owner_peer)):
        return
    var attached_actor: Node2D
    if perception > ATTACHED_EFFECT_VIEW_BASE:
        attached_actor = actors.get(perception - ATTACHED_EFFECT_VIEW_BASE)
        if not is_instance_valid(attached_actor):
            return
    var visual := EFFECT_PRESENTATION.create(appearance)
    var caster: Node2D = actors.get(owner_peer)
    var attached_body: WeakRef
    if is_instance_valid(attached_actor):
        attached_body = weakref(attached_actor.body)
        visual.set_meta("lan_perception_body", attached_body)
        visual.visibility_layer = attached_actor.body.visibility_layer
    if not light[0].is_empty() and is_instance_valid(caster):
        SKILL_LIGHT.attach(visual, light[0], light[1], caster)
    effects.add_child(visual)
    visual.global_position = at
    effect_replicas[entity] = {"node": visual, "at": at, "owner": owner_peer, "attached_body": attached_body}
    _effect_state(id, entity, at, appearance, light_offset)
    if perception in [0, 1]:
        PROJECTILE_PERCEPTION.register_visual(visual, stage, perception == 1)

@rpc("authority", "call_remote", "unreliable_ordered", 3)
func _effect_state(id: int, entity: int, at: Vector2, appearance: Array, light_offset: Vector2) -> void:
    if id != attempt or host or finished or not effect_replicas.has(entity):
        return
    var effect: Dictionary = effect_replicas[entity]
    effect.at = at
    effect.node.set_meta("terrain_light_offset", light_offset)
    if appearance.is_empty():
        return
    EFFECT_PRESENTATION.apply(effect.node, appearance, actors.get(effect.owner))

@rpc("authority", "call_remote", "reliable", 2)
func _effect_removed(id: int, entity: int) -> void:
    if id != attempt or not effect_replicas.has(entity):
        return
    effect_replicas[entity].node.queue_free()
    effect_replicas.erase(entity)

@rpc("authority", "call_remote", "reliable", 2)
func _effect_sound(id: int, owner_peer: int, path: String, at: Vector2, gain: float, pitch: float, bus: StringName) -> void:
    if id != attempt or host or finished or (owner_peer != 0 and not actors.has(owner_peer)):
        return
    var stream := load(path) as AudioStream
    if stream == null:
        return
    var audio := AudioStreamPlayer2D.new()
    audio.stream = stream
    audio.volume_db = gain
    audio.pitch_scale = pitch
    audio.bus = bus
    audio.set_meta("lan_effect_owner", owner_peer)
    effects.add_child(audio)
    audio.global_position = at
    audio.max_distance = 1800.0
    audio.attenuation = 1.0
    audio.finished.connect(audio.queue_free)
    audio.play()
