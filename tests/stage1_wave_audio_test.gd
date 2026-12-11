extends SceneTree

const STAGE := preload("res://scenes/stages/ancient_forest/Stage1QA.tscn")
const ENCOUNTER := preload("res://scripts/stages/ancient_forest/stage1_encounter.gd")
const LAN_MATCH := preload("res://scripts/multiplayer/lan_match.gd")

class PartyMember extends Node:
    var mode: String
    var test_health: float
    var max_health: float

    func _init(status: String, health: float, maximum: float) -> void:
        mode = status
        test_health = health
        max_health = maximum

func _initialize() -> void:
    run.call_deferred()

func run() -> void:
    var stage := STAGE.instantiate()
    root.add_child(stage)
    assert(stage.activate_character(1))
    var actor = stage.player
    actor.process_mode = Node.PROCESS_MODE_DISABLED
    var encounter := ENCOUNTER.new()
    encounter.stage = stage
    encounter.player = actor
    encounter.defer_start = true
    stage.add_child(encounter)
    encounter.set_physics_process(false)
    var audio = encounter.cinematic
    assert(audio.forest.stream is AudioStreamMP3, "The stage must use Forest Music.mp3")
    assert(audio.forest.stream.loop and is_equal_approx(audio.forest.volume_linear, 0.30))
    assert(audio.ambience.stream is AudioStreamWAV and audio.ambience.stream.loop_mode == AudioStreamWAV.LOOP_FORWARD)
    assert(audio.ambience.bus == &"Music" and is_equal_approx(audio.ambience.volume_linear, 0.20))
    assert(not audio.ambience.playing and not audio.forest.playing and not audio.wave_start.playing)
    encounter.begin_play()
    assert(audio.forest.playing and audio.ambience.playing)
    assert(audio.forest.bus == &"Music" and audio.battle.bus == &"Music")
    assert(audio.wave_start.bus == audio.wave_end.bus and audio.wave_growl.bus == &"SFX"
        and audio.wave_active.bus == &"SFX")
    var cue_bus := AudioServer.get_bus_index(audio.wave_start.bus)
    assert(cue_bus > 0 and AudioServer.get_bus_send(cue_bus) == &"SFX")
    assert(AudioServer.get_bus_effect_count(cue_bus) == 1)
    var limiter := AudioServer.get_bus_effect(cue_bus, 0) as AudioEffectHardLimiter
    assert(limiter != null and is_equal_approx(limiter.ceiling_db, -1.0))
    assert(is_equal_approx(audio.wave_start.volume_linear, 1.56))
    assert(is_equal_approx(audio.wave_growl.volume_linear, 1.0))
    assert(is_equal_approx(audio.wave_end.volume_linear, 1.30))
    assert(audio.wave_start.stream.get_length() > 1.0)
    assert(not audio.wave_start.stream.loop and not audio.wave_end.stream.loop)
    assert(audio.wave_growl.stream.loop_mode == AudioStreamWAV.LOOP_DISABLED)
    verify_audio_settings(actor.get_node("InGameOverlay"))

    encounter.waves[0] = []
    actor.test_health = 40.0
    encounter._begin_wave()
    assert(audio.wave_start.playing and not audio.wave_growl.playing)
    var delay: Tween = audio.wave_delay
    audio.play_wave_started(1)
    assert(audio.wave_delay == delay, "Duplicate starts must be ignored")
    delay.custom_step(0.99)
    assert(not audio.wave_growl.playing)
    delay.custom_step(0.02)
    assert(audio.wave_start.playing and audio.wave_growl.playing)
    encounter.active_wave_time_left = 0.0
    encounter.wave_time_left = 0.0
    encounter._physics_process(0.0)
    assert(audio.pursuit_wave == 0, "A clear takes priority over expiry on the same tick")
    assert(is_equal_approx(actor.test_health, 49.0))
    assert(audio.wave_end.playing and not audio.wave_start.playing and not audio.wave_growl.playing)
    encounter._physics_process(0.0)
    assert(is_equal_approx(actor.test_health, 49.0), "A clear can heal only once")

    audio.fade_battle(true)
    audio.music_fade.custom_step(2.0)
    assert(audio.battle.playing and audio.ambience.playing and not audio.forest.playing)
    assert(is_equal_approx(audio.battle.volume_linear, 0.46))
    audio.fade_battle(false)
    audio.music_fade.custom_step(2.0)
    assert(audio.forest.playing and audio.ambience.playing and not audio.battle.playing)
    assert(is_equal_approx(audio.forest.volume_linear, 0.30))

    encounter.waves[1] = []
    encounter._begin_wave()
    var early_delay: Tween = audio.wave_delay
    actor.test_health = 88.0
    encounter._physics_process(0.0)
    assert(is_equal_approx(actor.test_health, 90.0))
    assert(not early_delay.is_valid() and not audio.wave_growl.playing)
    verify_lan_roster(encounter)
    verify_pursuit(stage, encounter, actor)
    for frame in range(800):
        if not encounter.preparing_navigation:
            break
        await physics_frame
    assert(not encounter.preparing_navigation and encounter.boss_navigation_ready)
    encounter.wave = encounter.waves.size() - 1
    encounter._begin_wave()
    assert(encounter.wave_time_left == 960.0 and audio.active)
    encounter._physics_process(4.0)
    assert(encounter.wave_time_left == 960.0, "Leshen's entrance must hold the final wave timer")
    for frame in range(600):
        if not audio.active:
            break
        await physics_frame
    assert(not audio.active)
    encounter.pending.clear()
    var boss: Node = encounter.boss.monster_owner
    var boss_ai: Node = encounter.boss.leshen_ai
    var boss_start: Vector2 = boss.global_position
    assert(boss_ai.enabled and not boss_ai._sees_actor(actor))
    boss_ai.memory = 10.0
    boss_ai.last_seen = boss_start
    boss_ai.search_used = true
    assert(encounter.active_wave_time_left == 30.0 and not encounter.pursuit_active)
    encounter.active_wave_time_left = 1.0
    encounter.paused_for_death = true
    encounter._physics_process(4.0)
    assert(encounter.active_wave_time_left == 1.0 and encounter.wave_time_left == 960.0 and not encounter.pursuit_active)
    encounter.paused_for_death = false
    encounter._physics_process(1.0)
    assert(encounter.panel.stage_boss and encounter.panel.pursuit_label.text == "Pursuit active")
    assert(encounter.panel.detail.text.ends_with("15:59"))
    for frame in range(36):
        await physics_frame
    assert(boss_ai.memory > 0.0 and boss_ai.navigator.requested_goal == actor.body.global_position
        and boss_start.x - boss.global_position.x > 50.0, "Leshen must follow the wave sample while obsolete memory is active")
    assert(encounter.panel.hp.value == encounter.boss.monster_owner.health, "Pursuit must preserve Leshen's health bar value")
    actor.test_health = 50.0
    encounter.boss_defeated = true
    encounter._physics_process(0.0)
    assert(is_equal_approx(actor.test_health, 50.0), "Wait for the boss death shot")
    encounter.death_shot_done = true
    encounter._physics_process(0.0)
    assert(is_equal_approx(actor.test_health, 59.0))
    assert(encounter.state == encounter.State.FINISHED)
    assert(audio.wave_end.playing and not audio.ambience.playing and not audio.forest.playing and not audio.battle.playing)
    await verify_defeat(stage, encounter, actor)
    stage.queue_free()
    await process_frame
    print("STAGE1_WAVE_AUDIO_HEAL_OK")
    quit()

func verify_pursuit(stage: Node, encounter: Node, actor: Node) -> void:
    var expected_wave: int = encounter.wave + 1
    encounter.waves[encounter.wave] = []
    encounter._begin_wave()
    encounter.waves[expected_wave - 1] = [0, 0, 0]
    encounter.pending = [0, 0, 0]
    encounter.spawn_wait = 100.0
    assert(encounter.get("active_wave_time_left") == 30.0, "Each playable wave must start with a 30-second clock")
    encounter._physics_process(29.5)
    assert(encounter.panel.pursuit_label.text == "Pursuit in 1s")
    var audio: Node = encounter.cinematic
    assert(audio.wave_active.stream is AudioStreamWAV and audio.wave_active.bus == &"SFX")
    assert(not audio.wave_active.playing)
    var start: Vector2 = actor.body.global_position
    encounter.cinematic.active = true
    encounter._physics_process(1.0)
    assert(encounter.active_wave_time_left == 0.5, "Cinematics must hold the countdown")
    encounter.cinematic.active = false
    encounter._physics_process(0.5)
    assert(audio.wave_active.playing and audio.pursuit_wave == expected_wave)
    assert(encounter.panel.pursuit_label.text == "Pursuit active" and encounter.panel.hp.value == 3)
    audio.wave_active.stop()
    audio.play_wave_pursuit(expected_wave)
    assert(not audio.wave_active.playing, "A repeated pursuit cue must be ignored")
    assert(encounter.panel.hp.get_theme_stylebox("fill") == encounter.panel.pursuit_fill)
    assert(encounter.pursuit_points == [start])
    actor.body.global_position.x += 200.0
    audio.wave_active.stop()
    encounter._physics_process(9.5)
    assert(encounter.pursuit_points == [start], "A pursuit point must stay sampled until the next refresh")
    encounter._physics_process(0.5)
    assert(encounter.pursuit_points == [actor.body.global_position] and not audio.wave_active.playing)
    actor.body.global_position = start
    encounter._physics_process(10.0)
    assert(encounter.pursuit_points == [start] and not audio.wave_active.playing)
    var teammate: Node = stage.create_party_actor(0, false, null, 2)
    var teammate_start: Vector2 = teammate.body.global_position
    encounter._sample_pursuit([actor, teammate])
    assert(encounter.pursuit_points.size() == 2)
    actor.untargetable_left = 1.0
    encounter._advance_pursuit(0.1, [actor, teammate])
    assert(encounter.pursuit_points == [teammate_start], "An unavailable P1 must leave the other seat's frozen position")
    actor.untargetable_left = 0.0
    teammate.free()
    encounter._advance_pursuit(0.1, [actor])
    assert(encounter.pursuit_points.is_empty(), "Do not reacquire P1 until the next sample")
    encounter.pending.clear()
    encounter._clear_wave([actor])
    encounter._update_panel()
    assert(not encounter.panel.pursuit_label.visible)
    assert(encounter.panel.hp.get_theme_stylebox("fill") != encounter.panel.pursuit_fill)

func verify_audio_settings(overlay: Node) -> void:
    var old_path: String = overlay.settings_path
    var music := AudioServer.get_bus_index("Music")
    var sfx := AudioServer.get_bus_index("SFX")
    var old_music := AudioServer.get_bus_volume_linear(music)
    var old_sfx := AudioServer.get_bus_volume_linear(sfx)
    var music_muted := AudioServer.is_bus_mute(music)
    var sfx_muted := AudioServer.is_bus_mute(sfx)
    overlay.settings_path = "user://stage1_wave_audio_test_%d.cfg" % Time.get_ticks_usec()
    overlay.set_volume("SFX", 0.5)
    overlay.set_volume("Music", 0.0)
    assert(AudioServer.is_bus_mute(music) and not AudioServer.is_bus_mute(sfx))
    assert(is_equal_approx(AudioServer.get_bus_volume_linear(sfx), 0.5))
    overlay.set_volume("Music", 0.4)
    overlay.set_volume("SFX", 0.0)
    assert(not AudioServer.is_bus_mute(music) and AudioServer.is_bus_mute(sfx))
    assert(is_equal_approx(AudioServer.get_bus_volume_linear(music), 0.4))
    AudioServer.set_bus_volume_linear(music, old_music)
    AudioServer.set_bus_volume_linear(sfx, old_sfx)
    AudioServer.set_bus_mute(music, music_muted)
    AudioServer.set_bus_mute(sfx, sfx_muted)
    assert(DirAccess.remove_absolute(ProjectSettings.globalize_path(overlay.settings_path)) == OK)
    overlay.settings_path = old_path

func verify_lan_roster(encounter: Node) -> void:
    var roster := LAN_MATCH.new()
    var rogue := PartyMember.new("alive", 40.0, 90.0)
    var paladin := PartyMember.new("alive", 60.0, 130.0)
    var downed := PartyMember.new("downed", 0.0, 120.0)
    var ghost := PartyMember.new("ghost", 0.0, 100.0)
    roster.actors = {1: rogue, 2: paladin, 3: downed, 4: ghost}
    encounter.waves[2] = []
    encounter._begin_wave()
    encounter._clear_wave(roster.living_players())
    assert(is_equal_approx(rogue.test_health, 49.0) and is_equal_approx(paladin.test_health, 73.0))
    assert(downed.test_health == 0.0 and ghost.test_health == 0.0)
    for member in roster.actors.values():
        member.free()
    roster.free()

func verify_defeat(stage: Node2D, previous: Node, actor: Node) -> void:
    previous.queue_free()
    await process_frame
    var encounter := ENCOUNTER.new()
    encounter.stage = stage
    encounter.player = actor
    encounter.defer_start = true
    stage.add_child(encounter)
    encounter.set_physics_process(false)
    encounter.begin_play()
    encounter.waves[0] = []
    encounter._begin_wave()
    var audio = encounter.cinematic
    var delay: Tween = audio.wave_delay
    actor.test_health = 0.0
    encounter._physics_process(0.0)
    assert(audio.cleared_wave == 0 and actor.test_health == 0.0)
    assert(not delay.is_valid() and not audio.wave_end.playing and not audio.forest.playing)
    encounter.queue_free()
    await process_frame

    var final := ENCOUNTER.new()
    final.stage = stage
    final.player = actor
    final.defer_start = true
    stage.add_child(final)
    final.set_physics_process(false)
    final.begin_play()
    actor.test_health = actor.max_health
    final.wave = final.waves.size() - 1
    final._begin_wave()
    final.cinematic.stop()
    final.boss_defeated = true
    final.death_shot_done = true
    final.spawn_wait = 30.0
    final.wave_time_left = 0.5
    var outcomes: Array[Array] = []
    final.finished.connect(func(cleared: bool, reason: String): outcomes.append([cleared, reason]))
    final._physics_process(0.5)
    assert(outcomes == [[false, "Time expired."]], "Surviving adds must still count at final-wave expiry")
    await physics_frame
    await physics_frame
    await physics_frame
