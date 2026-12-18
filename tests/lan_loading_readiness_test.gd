extends SceneTree

const PROGRESS = preload("res://scripts/solo_stage_progress.gd")
const SCENARIOS = preload("res://scripts/stages/ancient_forest/stage1_scenarios.gd")
const ALLY_SUPPORT = preload("res://tests/fixtures/lan_ally_support.gd")
const PORT := 17777

var session: Node
var main: Node
var host := false
var previous_room_phase := ""
var returned_from_result := false

func _initialize() -> void:
    run.call_deferred()

func run() -> void:
    var args := OS.get_cmdline_user_args()
    var port := PORT
    for argument in args:
        if argument.begins_with("port="):
            port = argument.trim_prefix("port=").to_int()
    host = "host" in args
    var extra_class := &"rogue" if "extra-rogue" in args else &"archer" if "extra-archer" in args else &""
    var support := "ally-paladin" in args or "ally-priest" in args
    var source_class := &"priest" if "ally-priest" in args else &"paladin"
    var observer := "support-observer" in args
    var source := host != ("caster-guest" in args) and not observer
    var expected := 3 if support else 4 if "four" in args else 2
    session = root.get_node_or_null("LanSession")
    if not check(session != null, "LAN session autoload missing"): return
    session.room_changed.connect(_observe_room_phase)
    change_scene_to_file("res://scenes/Main.tscn")
    await scene_changed
    main = current_scene
    main.progress_path = OS.get_environment("TEMP").path_join("lan-smoke-%d.cfg" % OS.get_process_id())
    if not check(not FileAccess.file_exists(main.progress_path), "The LAN test needs a fresh save"): return
    if host:
        session.configure_identity(("SupportCaster" if source else "SupportRecipient") if support else "LoopbackHost", main.progress_path)
        if not check(session.host_room(port) == OK, "Could not host the loopback room"): return
        print("LAN_HOST_LISTENING ", port)
        if not check(await until(func(): return session.snapshot.get("players", []).size() == expected, 20), "Guests did not join"): return
        session.start_map()
    else:
        session.configure_identity(("SupportObserver" if observer else "SupportCaster" if source else "SupportRecipient") if support else "LoopbackJoin", main.progress_path)
        if not check(session.join_room("127.0.0.1", port) == OK, "Could not connect to the loopback room"): return
    var allowed_map_phases := ["map_list"] if extra_class == &"" and not support else ["map_list", "map_details", "selecting"]
    if not check(await until(func(): return phase() in allowed_map_phases), "Map list did not mirror"): return
    if host:
        await create_timer(0.35).timeout
        session.request_open_map(&"ancient_forest")
    if not check(await until(func(): return phase() in ["map_details", "selecting"]), "A fresh host save could not open Ancient Forest"): return
    if host:
        session.set_scenario(1)
        if not check(session.snapshot.scenario == 0, "A fresh host was allowed to choose Dark"): return
        await create_timer(0.7).timeout
        session.confirm_map()
    if not check(await until(func(): return phase() == "selecting" and entry() != null), "Character Selection did not open"): return
    var class_id := &"warrior" if host else (&"priest" if extra_class == &"" else extra_class)
    if support:
        class_id = &"archer" if observer else source_class if source else &"warrior"
    session.set_hovered_class(class_id)
    session.set_class_ready(class_id, true)
    if support:
        if not await verify_arena_presentation(): return
        if not await ALLY_SUPPORT.run(self, entry().lan_match, source_class == &"priest"): return
        print("LAN_ALLY_SUPPORT_OK ", "observer" if observer else "host" if host else "guest")
        await create_timer(0.7 if not host else 1.2).timeout
        quit()
        return
    if extra_class != &"":
        if not check(await until(func(): return phase() == "playing" and is_instance_valid(entry()) and entry().lan_started, 60), "Extra guest did not reach the arena"): return
        if not check(await until(func(): return phase() == "map_details" and session.snapshot.scenario == 1, 90), "Extra guest did not return after Retry and clear"): return
        print("LAN_EXTRA_PLAYER_OK ", extra_class)
        quit()
        return
    if not check(await until(func(): return phase() == "countdown"), "Two Ready actions did not start the countdown"): return
    if not host:
        paused = true
    if not check(await until(func(): return phase() == "loading"), "Countdown did not finish"): return
    if not check(await until(func(): return session.snapshot.get("players", [])[0].load == "Ready", 45), "Host failed to prepare Ancient Forest"): return
    if not check(phase() == "loading" and not entry().lan_started, "Arena started while the guest was delayed"): return
    if host and not check(is_instance_valid(entry().loading_view) and entry().loading_view.find_child("CancelLoad", true, false) == null, "LAN loading still offers an exit button"): return
    paused = false
    if not await verify_arena_presentation(): return
    if not check(session.snapshot.players.size() == expected, "A player left before the arena started"): return
    print("LAN_STAGE_PLAYING ", "host" if host else "guest")
    if not host:
        await create_timer(0.25).timeout
        if not check(session.send_chat_message("Ready [b]to play[/b]"), "Guest could not send arena chat"): return
    if not check(await until(func(): return has_guest_chat()), "Guest chat did not reach both arena views"): return
    var hud: Node = entry().stage.player.get_node("SkillHUD")
    if not check(await until(func(): return is_instance_valid(hud.latency_label) and hud.latency_label.visible and hud.latency_label.text.trim_suffix(" ms").to_int() > 0), "Live LAN ping did not reach the local HUD"): return
    var match_runtime: Node = entry().lan_match
    var guest_actor: Node = match_runtime.actors[session.snapshot.players[1].peer_id]
    if not check(guest_actor.body.get_node("LanPlayerName").text == "LoopbackJoin", "Guest name is missing above the character"): return
    var feed: Node = match_runtime.party_chat.get_node("CompactFeed")
    if not check(await until(func(): return feed.get_children().any(func(row: Label): return row.text == "LoopbackJoin: Ready [b]to play[/b]")), "Arena chat did not render the message literally"): return
    var start_x: float = guest_actor.body.global_position.x
    if not host:
        if not check(match_runtime.party_chat.open_chat(), "Guest could not open the arena composer"): return
        Input.action_press("qa_right")
        await create_timer(0.3).timeout
        match_runtime.party_chat.close_chat()
        await create_timer(0.3).timeout
        if not check(absf(guest_actor.body.global_position.x - start_x) < 8.0, "A movement input held through chat triggered movement"): return
        Input.action_release("qa_right")
        await create_timer(0.5).timeout
        Input.action_press("qa_right")
    var guest_moved := await until(func(): return guest_actor.body.global_position.x > start_x + 24.0, 5)
    if not host:
        Input.action_release("qa_right")
    if not check(guest_moved, "Guest movement did not reach the authoritative arena"): return
    if not host:
        await create_timer(0.25).timeout
        Input.action_press("qa_attack")
    var guest_attacked := await until(func(): return str(guest_actor.current.animation).begins_with("attack"), 5)
    if not host:
        Input.action_release("qa_attack")
    if not check(guest_attacked, "Guest attack did not synchronize"): return
    if host:
        var old_health: float = guest_actor.test_health
        guest_actor.receive_stage_damage(6.0)
        if not check(is_equal_approx(guest_actor.test_health, old_health - 6.0), "The host must apply the full hit to a Priest with zero Armor before synchronizing HP"): return
    else:
        if not check(await until(func(): return guest_actor.transition == "" and guest_actor.test_health < guest_actor.max_health), "The guest did not finish attacking or receive damage"): return
        Input.action_press("qa_skill_weapon")
        var holding := await until(func(): return guest_actor.transition == "rogue_priest_hold", 4)
        Input.action_release("qa_skill_weapon")
        if not check(holding, "The guest did not finish charging Radiant Burst"): return
    if not check(await until(has_radiant_healing_light, 8), "Guest Radiant Burst heal light did not appear"): return
    if "guest-departs" in OS.get_cmdline_user_args():
        await verify_departure(match_runtime, guest_actor)
        return
    if host:
        await create_timer(0.8).timeout
        if match_runtime.encounter.wave == 0:
            match_runtime.encounter.time_left = 0.0
            if not check(await until(func(): return match_runtime.encounter.wave == 1), "The first regular wave did not start"): return
        match_runtime.encounter.wave_time_left = 0.5
    if not check(await until(func(): return is_instance_valid(entry()) and is_instance_valid(entry().result)), "The shared timeout result failed to open"): return
    var result = entry().result.get_node("ResultLayer/ResultPopup")
    if not check(result.canvas.get_node("Outcome").text == "STAGE FAILED" and result.canvas.get_node("Retry").visible == host, "Result or Retry role differs from server state"): return
    if not check(result.notice.text == "Time expired.", "All LAN players must see the same timeout reason"): return
    if not check(not FileAccess.file_exists(main.progress_path), "A failed match wrote stage progress"): return
    if host:
        await create_timer(1.0).timeout
        session.retry_match()
    if not check(await until(func(): return phase() in ["loading", "revealing"]), "Retry did not reopen Loading"): return
    if not await verify_arena_presentation(): return
    if not check(has_guest_chat(), "Retry lost the party chat history"): return
    match_runtime = entry().lan_match
    if not check(match_runtime.player.get_node("SkillHUD").active_status_effects.is_empty(), "Retry retained an earlier attempt's support status"): return
    if not await verify_lan_slope(match_runtime): return
    if not await verify_wave_opening(match_runtime): return
    if not await verify_recipient_status_and_revive(match_runtime): return
    if host and not await clear_host_stage(match_runtime.encounter, true): return
    if not host and not await verify_wave_clear_and_music(match_runtime): return
    if not check(await until(func(): return phase() == "result" and is_instance_valid(entry().result), 45), "The shared clear result did not open"): return
    if not check(await until(func(): return match_runtime.finished), "The final runtime state did not reach the guest"): return
    if not check(match_runtime.cinematic.cleared_wave == SCENARIOS.get_rules(0).waves.size() and party_has_wave_heal(match_runtime), "The final cue or authoritative final heal is missing"): return
    if not check(not match_runtime.cinematic.forest.playing and not match_runtime.cinematic.battle.playing, "Stage music continued after the result"): return
    if not check(session.snapshot.players.size() == expected, "The final result did not reach the full roster"): return
    if not check(session.snapshot.cleared and session.snapshot.max_tier == 1, "Clearing Dim did not unlock Dark in the room"): return
    if not check(FileAccess.file_exists(main.progress_path) == host and PROGRESS.highest_unlocked_ancient_forest_tier(main.progress_path) == (1 if host else 0), "Only the host should save the next Scenario unlock"): return
    if host:
        await create_timer(1.0).timeout
        session.return_to_lobby()
    if not check(await until(func(): return returned_from_result and entry() == null), "The party did not return to the lobby"): return
    if not check(has_guest_chat(), "Returning to the lobby lost the party chat history"): return
    if host:
        session.start_map()
        session.request_open_map(&"ancient_forest")
        session.set_scenario(2)
        if not check(session.snapshot.scenario == 0, "Clearing Dim unlocked Pitch Black early"): return
        session.set_scenario(1)
    if not check(await until(func(): return phase() == "map_details" and session.snapshot.scenario == 1), "The same party could not select Dark after a Dim clear"): return
    print("LAN_LOADING_READINESS_OK ", "host" if host else "guest")
    if host:
        DirAccess.remove_absolute(main.progress_path)
        await create_timer(1.0).timeout
    quit()

func _observe_room_phase(snapshot: Dictionary) -> void:
    var next_phase: String = snapshot.get("phase", "")
    # The host can reopen the map before the guest's next process frame.
    if next_phase == "lobby" and previous_room_phase == "result":
        returned_from_result = true
    previous_room_phase = next_phase


func phase() -> String:
    return session.snapshot.get("phase", "")

func has_guest_chat() -> bool:
    return session.chat_history.any(func(line: Dictionary): return line.kind == "message" and line.author == "LoopbackJoin" and line.text == "Ready [b]to play[/b]")

func has_radiant_healing_light() -> bool:
    for group in ["terrain_impact_lights", "terrain_skill_lights"]:
        for light in get_nodes_in_group(group):
            var source = light.source.get_ref()
            if is_instance_valid(source) and source.get_meta("terrain_skill_action", "") == "radiant_healing_burst":
                return true
    return false

func entry() -> Node:
    return main.get_node_or_null("LanStageEntry")

func verify_lan_slope(runtime: Node) -> bool:
    var manager: Node2D
    var target: Node
    var original: Vector2
    if host:
        var encounter: Node = runtime.encounter
        target = runtime.actors[session.snapshot.players[1].peer_id]
        original = target.body.global_position
        manager = encounter._manager(encounter.routes, true)
        manager.spawn(2, target, true, Vector2(2380, 1428))
        # Settle the Treant before placing a stationary target below the ramp.
        var treant: Node2D = manager.monster_owner
        treant.roam_time = 99.0
        manager._finish_appearance()
        if not check(await until(func(): return treant.is_on_floor(), 3), "LAN Treant did not settle on the slope"): return false
        target.body.global_position = Vector2(2070, 1664)
        treant.facing = -1
        encounter.monster_spawned.emit(manager, 2)
    if not check(await until(func():
        return runtime.mobs.has(2) and runtime.mobs[2].global_position.x < 2330.0, 5),
        "LAN Treant failed to pursue a stationary guest downslope"): return false
    if host:
        await create_timer(0.4).timeout
        manager.queue_free()
        target.body.global_position = original
    return true

func verify_wave_opening(runtime: Node) -> bool:
    var audio: Node = runtime.cinematic
    if not check(audio.forest.playing and audio.opened_wave == 0, "The forest loop or quiet opening is missing"): return false
    if host:
        await create_timer(0.4).timeout
        runtime.encounter.time_left = 0.0
    if not check(await until(func(): return audio.opened_wave == 1 and audio.wave_start.playing and not audio.wave_growl.playing), "Wave Start did not play before Growl"): return false
    if not check(await until(func(): return audio.wave_start.playing and audio.wave_growl.playing, 3), "Wave Growl did not follow Wave Start"): return false
    var panel = runtime.player.get_node("EncounterQA")
    if not check(await until(func(): return panel.get("pursuit_label") != null and panel.pursuit_label.text.begins_with("Pursuit in") and " • 02:" in panel.title.text), "The active wave countdown did not reach the HUD"): return false
    if host:
        runtime.encounter.active_wave_time_left = 0.5
    return check(await until(func(): return audio.pursuit_wave == 1 and audio.wave_active.playing and panel.pursuit_label.text == "Pursuit active" and panel.hp.get_theme_stylebox("fill") == panel.pursuit_fill, 5), "The pursuit cue and HUD did not sync on expiry")

func verify_recipient_status_and_revive(runtime: Node) -> bool:
    var leader: Node = runtime.actors[1]
    var priest: Node = runtime.actors[session.snapshot.players[1].peer_id]
    var hud: Node = runtime.player.get_node("SkillHUD")
    if host:
        priest.body.global_position = leader.body.global_position + Vector2(76, 0)
        priest.facing = -1
        priest.set_skill_aim(1, Vector2.LEFT * 100.0, leader.body.global_position)
        priest._launch_bolt()
        leader.get_node("MossRoot").apply_root()
        var poison := priest.get_node("MonsterQAPoison")
        poison.apply_poison()
        poison.apply_poison()
        priest.get_node("MonsterQASlow").apply_slow("spider_web", 0.35, 2.0)
    var expected := ["penance_absorption", "root"] if host else ["poison", "web_slow"]
    if not check(await until(func():
        var ids: Array = hud.active_status_effects.map(func(effect: Dictionary): return effect.id)
        for id in expected:
            var index := ids.find(id)
            if index < 0:
                return false
            var slot: Dictionary = hud.party_status.status_slots[index]
            if not slot.frame.visible or slot.icon.texture == null:
                return false
        return true, 4),
        "The recipient's status strip missed a party buff or monster effect"): return false
    if not host:
        var toxin: Array = hud.active_status_effects.filter(func(effect: Dictionary): return effect.id == "poison")
        if not check(toxin[0].stacks == 2 and toxin[0].seconds > 0.0, "The guest got the wrong Poison stack count"): return false
    var leader_row: Dictionary = hud.party_status.party_rows[0 if host else 1]
    if not check(await until(func(): return leader_row.shield.visible and leader_row.value.text.ends_with(" + 4"), 4),
        "The Penance recipient's shield was missing from the health bar"): return false
    if host:
        await create_timer(0.35).timeout
        var health: float = leader.test_health
        leader.receive_stage_damage(2.0)
        if not check(is_equal_approx(runtime.party_shield(1), 4.0), "A fully armored hit depleted Penance"): return false
        leader.receive_stage_damage(4.0)
        if not check(is_equal_approx(leader.test_health, health), "Penance damage leaked into HP"): return false
    if not check(await until(func(): return leader_row.shield.visible and leader_row.value.text.ends_with(" + 2"), 4),
        "Shield consumption did not update both players' health bars"): return false
    if host:
        await create_timer(0.35).timeout
        leader.receive_stage_damage(4.0)
    if not check(await until(func(): return not leader_row.shield.visible, 4),
        "An exhausted Penance shield stayed on the health bar"): return false
    if host:
        await create_timer(0.35).timeout
        leader.receive_stage_damage(9999.0)
    if not check(await until(func(): return leader.mode == "downed" and priest.mode == "alive", 5),
        "P1 did not become revivable while the guest stayed alive"): return false
    if not host:
        Input.action_press("qa_ally_revive")
    var revived := await until(func(): return leader.mode == "alive" and leader.test_health > 0.0, 8)
    if not host:
        Input.action_release("qa_ally_revive")
    return check(revived and phase() == "playing", "The guest could not revive P1 and continue the wave")

func party_has_wave_heal(runtime: Node) -> bool:
    return runtime.actors.values().all(func(actor: Node):
        return is_equal_approx(actor.test_health, 50.0 + actor.max_health * 0.10))

func verify_wave_clear_and_music(runtime: Node) -> bool:
    var audio: Node = runtime.cinematic
    if not check(await until(func(): return audio.cleared_wave == 1 and audio.wave_end.playing and party_has_wave_heal(runtime)), "The first LAN clear cue or party heal did not synchronize"): return false
    if not check(await until(func(): return audio.battle.playing and not audio.forest.playing, 30), "The guest did not switch to boss music"): return false
    return check(await until(func(): return audio.forest.playing and not audio.battle.playing, 15), "The guest did not return to forest music after Leshen")

func clear_host_stage(encounter: Node, check_wave_rewards := false) -> bool:
    var boss_first := "boss-first" in OS.get_cmdline_user_args()
    var final_wave: int = encounter.waves.size()
    for number in range(1, final_wave + 1):
        encounter.time_left = 0.0
        if not check(await until(func(): return encounter.wave == number), "A LAN wave did not begin"): return false
        if number == final_wave:
            if not check(await until(func(): return not encounter.cinematic.active and not encounter.boss.monster_owner.appearance_locked), "Leshen's entrance did not finish"): return false
            if check_wave_rewards and not check(await until(func():
                return encounter.cinematic.battle.playing and not encounter.cinematic.forest.playing), "The host did not switch to boss music"): return false
            if boss_first:
                encounter.boss.monster_owner.receive_test_hit(10000.0)
                if not check(await until(func(): return encounter.death_shot_done), "Leshen's death cinematic did not finish"): return false
                if not check(phase() == "playing" and encounter.remaining() > 0, "The arena cleared before the final adds"): return false
        if check_wave_rewards and number in [1, final_wave]:
            for actor in encounter.lan_match.actors.values():
                actor.test_health = 50.0
        for frame in range(400):
            if encounter.remaining() == 0: break
            for monster in encounter.undefeated.values():
                if is_instance_valid(monster):
                    if monster.appearance_locked: monster.get_parent()._finish_appearance()
                    monster.receive_test_hit(10000.0)
            encounter.spawn_wait = 0.0
            await physics_frame
        if not check(encounter.remaining() == 0, "A LAN wave could not finish"): return false
        if number == final_wave and not boss_first:
            if not check(phase() == "playing" and encounter.boss.monster_owner.alive, "Adds alone cleared the arena"): return false
            encounter.boss.monster_owner.receive_test_hit(10000.0)
        await physics_frame
        await physics_frame
        if check_wave_rewards and number == 1:
            if not check(encounter.cinematic.wave_end.playing and party_has_wave_heal(encounter.lan_match), "The host missed the first clear cue or party heal"): return false
            await create_timer(0.5).timeout
    return true

func verify_arena_presentation() -> bool:
    if not check(await until(func():
        var node := entry()
        return is_instance_valid(node) and node.lan_started and node.lan_attempt == session.snapshot.get("attempt_id") and phase() == "playing",
        45), "The party did not reach the arena automatically"): return false
    var stage: Node2D = entry().stage
    var hud: Node = stage.player.get_node("SkillHUD")
    var encounter_hud: Node = stage.player.get_node("EncounterQA")
    var mask := stage.get_node("SharedPerceptionLighting")
    var viewer: Vector2 = stage.player.body.global_position + Vector2(0, -40)
    if not check(entry().lan_revealed and stage.visible and not is_instance_valid(entry().loading_view) and stage.get_node_or_null("LanMatch") != null, "Stage was not fully revealed before play"): return false
    if not check(hud.party_status.party_rows[0].portrait.texture != null and not hud.cancel_control.visible and mask.mask_material.get_shader_parameter("viewer").distance_to(viewer) < 12.0 and stage.has_meta("_perception_ray_origin"), "LAN arena revealed before the HUD and forest view were prepared"): return false
    if not check(encounter_hud.visible and is_equal_approx(encounter_hud.panel.modulate.a, 1.0) and encounter_hud.hp_text.text == "10s", "LAN wave panel must be ready before play"): return false
    if not check(not session.snapshot.has("modifiers") and entry().lan_match.overlay.current_view.is_empty(), "LAN still uses a modifier roll or selection gate"): return false
    return not host or check(entry().lan_match.encounter.waves == SCENARIOS.get_rules(0).waves, "LAN wave roster differs from base Scenario")

func verify_departure(match_runtime: Node, guest_actor: Node) -> void:
    if not host:
        if not check(await until(func(): return match_runtime.state == 1), "Guest did not see the first wave"): return
        await create_timer(2.0).timeout
        session.leave_room()
        if not check(await until(func(): return phase().is_empty() and entry() == null), "Guest could not leave the stage"): return
        if not check(not FileAccess.file_exists(main.progress_path), "Departing guest received progress"): return
        print("LAN_DEPARTURE_OK guest")
        quit()
        return
    var encounter: Node = match_runtime.encounter
    encounter.time_left = 0.0
    if not check(await until(func(): return not encounter.managers.is_empty()), "No monster appeared to target the guest"): return
    var manager: Node = encounter.managers[0]
    manager.retarget(guest_actor)
    if not check(manager.monster_owner.target == guest_actor, "Monster did not acquire the departing guest"): return
    if not check(await until(func(): return match_runtime.actors.size() == 1), "Host did not remove the departing guest"): return
    await physics_frame
    if not check(phase() == "playing" and manager.monster_owner.target == entry().stage.player, "Monster kept the departed player or the match stopped"): return
    if not check(await until(func(): return session.chat_history.any(func(line: Dictionary): return line.kind == "system" and line.text == "LoopbackJoin left the game")), "Guest departure did not reach the chat log"): return
    if not check(session.chat_history.filter(func(line: Dictionary): return line.text == "LoopbackJoin left the game").size() == 1, "Guest departure appeared twice in chat"): return
    var feed: Node = match_runtime.party_chat.get_node("CompactFeed")
    if not check(await until(func(): return feed.get_children().any(func(row: Label): return row.text == "LoopbackJoin left the game")), "Guest departure did not render in the arena chat feed"): return
    if not await clear_host_stage(encounter): return
    if not check(await until(func(): return phase() == "result" and session.snapshot.cleared, 45), "Host could not finish after the guest left"): return
    if not check(PROGRESS.highest_unlocked_ancient_forest_tier(main.progress_path) == 1, "Host clear after a departure did not save"): return
    DirAccess.remove_absolute(main.progress_path)
    print("LAN_DEPARTURE_OK host")
    quit()

func until(condition: Callable, seconds := 10) -> bool:
    var deadline := Time.get_ticks_msec() + seconds * 1000
    while Time.get_ticks_msec() < deadline:
        if condition.call(): return true
        await process_frame
    return false

func check(accepted: bool, reason: String) -> bool:
    if not accepted:
        push_error(reason)
        quit(1)
    return accepted
