extends CanvasLayer

const FOREST := "res://assets/audio/stage1/Forest Music.mp3"
const AMBIENCE := "res://assets/audio/stage1/Forest 2.wav"
const BATTLE := "res://assets/audio/stage1/4 Battle Track LOOP TomMusic.wav"
const WAVE_START := "res://assets/audio/stage1/Wave Start.mp3"
const WAVE_GROWL := "res://assets/audio/stage1/Wave Growl.wav"
const WAVE_ACTIVE := "res://assets/audio/stage1/Wave Active.wav"
const WAVE_END := "res://assets/audio/stage1/Wave End.mp3"
const FOREST_GAIN := 0.30
const AMBIENCE_GAIN := 0.20
const BATTLE_GAIN := 0.46
const WAVE_START_BASE_GAIN := 1.2
const WAVE_CUE_BUS := &"Wave Cues"
const WAVE_CUE_BOOST := 1.3
const WAVE_GROWL_DELAY := 1.0
var stage: Node2D
var player: Node2D
var lan_match: Node
var active := false
var bars: Array[ColorRect] = []
var title: Label
var forest: AudioStreamPlayer
var ambience: AudioStreamPlayer
var defer_ambience := false
var battle: AudioStreamPlayer
var wave_start: AudioStreamPlayer
var wave_growl: AudioStreamPlayer
var wave_end: AudioStreamPlayer
var wave_active: AudioStreamPlayer
var wave_delay: Tween
var opened_wave := 0
var cleared_wave := 0
var pursuit_wave := 0
var camera: Camera2D
var follow: Camera2D
var follow_point: Vector2
var saved_modes: Dictionary = {}
var saved_visibility: Dictionary = {}
var shot: Tween
var music_fade: Tween
var framed_boss: Node2D

func _ready() -> void:
    layer = 50
    camera = stage.get_node("Camera2D")
    follow = player.get_node("Camera2D")
    for edge in [0.0, 1.0]:
        var bar := ColorRect.new()
        bar.color = Color.BLACK
        bar.anchor_bottom = edge
        bar.anchor_top = edge
        bar.anchor_right = 1.0
        bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
        add_child(bar)
        bars.append(bar)
    title = Label.new()
    title.text = "Ancient Forest"
    title.anchor_right = 1.0
    title.anchor_top = 0.23
    title.anchor_bottom = 0.43
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    title.add_theme_font_size_override("font_size", 48)
    title.add_theme_color_override("font_color", Color("ffe1aa"))
    title.add_theme_color_override("font_outline_color", Color("1b1009"))
    title.add_theme_constant_override("outline_size", 6)
    title.mouse_filter = Control.MOUSE_FILTER_IGNORE
    title.modulate.a = 0.0
    add_child(title)
    var opening := create_tween()
    opening.tween_property(title, "modulate:a", 1.0, 0.9)
    opening.tween_interval(2.1)
    opening.tween_property(title, "modulate:a", 0.0, 0.8)
    forest = _audio(FOREST, "Music", FOREST_GAIN, true)
    ambience = _audio(AMBIENCE, "Music", AMBIENCE_GAIN, true)
    battle = _audio(BATTLE, "Music", 0.0, true)
    _ensure_wave_cue_bus()
    wave_start = _audio(WAVE_START, WAVE_CUE_BUS, WAVE_START_BASE_GAIN * WAVE_CUE_BOOST)
    wave_growl = _audio(WAVE_GROWL, "SFX", 1.0)
    wave_end = _audio(WAVE_END, WAVE_CUE_BUS, WAVE_CUE_BOOST)
    wave_active = _audio(WAVE_ACTIVE, "SFX", 1.0)
    if not defer_ambience:
        start_ambience()

func _ensure_wave_cue_bus() -> void:
    if AudioServer.get_bus_index(WAVE_CUE_BUS) >= 0:
        return
    if AudioServer.get_bus_index("SFX") < 0:
        AudioServer.add_bus()
        AudioServer.set_bus_name(AudioServer.bus_count - 1, "SFX")
    AudioServer.add_bus()
    var index := AudioServer.bus_count - 1
    AudioServer.set_bus_name(index, WAVE_CUE_BUS)
    AudioServer.set_bus_send(index, "SFX")
    var limiter := AudioEffectHardLimiter.new()
    limiter.ceiling_db = -1.0
    AudioServer.add_bus_effect(index, limiter)

func start_ambience() -> void:
    if forest.stream and not forest.playing:
        forest.play()
    if ambience.stream and not ambience.playing:
        ambience.play()

func _audio(path: String, bus_name: String, gain: float, loop := false) -> AudioStreamPlayer:
    var audio := AudioStreamPlayer.new()
    audio.bus = bus_name
    audio.volume_linear = gain
    var source := load(path) as AudioStream
    if source:
        var stream := source.duplicate() as AudioStream
        if stream is AudioStreamMP3:
            stream.loop = loop
        elif stream is AudioStreamWAV:
            stream.loop_mode = AudioStreamWAV.LOOP_FORWARD if loop else AudioStreamWAV.LOOP_DISABLED
            if loop:
                stream.loop_begin = 0
                stream.loop_end = roundi(stream.get_length() * stream.mix_rate)
        audio.stream = stream
    add_child(audio)
    return audio

func fade_battle(incoming: bool) -> void:
    var next := battle if incoming else forest
    var previous := forest if incoming else battle
    if next.stream == null:
        return
    if music_fade:
        music_fade.kill()
    if not next.playing:
        next.volume_linear = 0.0
        next.play()
    var seconds := 1.7 if incoming else 1.6
    music_fade = create_tween().set_parallel(true)
    music_fade.tween_property(next, "volume_linear", BATTLE_GAIN if incoming else FOREST_GAIN, seconds)
    music_fade.tween_property(previous, "volume_linear", 0.0, seconds)
    music_fade.chain().tween_callback(previous.stop)

func play_wave_started(wave: int) -> void:
    if wave <= opened_wave:
        return
    opened_wave = wave
    wave_active.stop()
    _stop_wave_opening()
    wave_start.play()
    wave_delay = create_tween()
    wave_delay.tween_interval(WAVE_GROWL_DELAY)
    wave_delay.tween_callback(wave_growl.play)

func play_wave_pursuit(wave: int) -> void:
    if wave != opened_wave or wave <= cleared_wave or wave <= pursuit_wave:
        return
    pursuit_wave = wave
    wave_active.play()

func play_wave_cleared(wave: int) -> void:
    if wave != opened_wave or wave <= cleared_wave:
        return
    cleared_wave = wave
    wave_active.stop()
    _stop_wave_opening()
    wave_end.play()

func _stop_wave_opening() -> void:
    if wave_delay:
        wave_delay.kill()
        wave_delay = null
    wave_start.stop()
    wave_growl.stop()

func begin(boss: Node2D, death: bool, framed: Callable) -> void:
    if active: return
    active = true
    title.hide()
    follow_point = follow.get_screen_center_position()
    stage.cinematic_camera = true
    stage.set_meta("stage_cinematic_subject", weakref(boss))
    stage.perception_overlay.hide()
    boss.modulate.a = 1.0
    boss.get_parent().modulate.a = 1.0
    camera.zoom = follow.zoom
    camera.global_position = follow_point
    camera.enabled = true
    camera.make_current()
    player.get_node("SkillHUD").cancel_pointer_inputs()
    if is_instance_valid(lan_match):
        lan_match.set_cinematic_active(true)
    else:
        saved_modes[player] = player.process_mode
        player.process_mode = Node.PROCESS_MODE_DISABLED
    for path in ["SkillHUD", "InGameOverlay", "EncounterQA"]:
        var hud: CanvasLayer = player.get_node(path)
        saved_modes[hud] = hud.process_mode
        saved_visibility[hud] = hud.visible
        hud.process_mode = Node.PROCESS_MODE_DISABLED
        hud.hide()
    for action in ["qa_left", "qa_right", "qa_jump", "qa_crouch", "qa_attack", "qa_dash", "qa_skill_weapon", "qa_skill_1", "qa_skill_2", "qa_skill_3"]:
        if InputMap.has_action(action): Input.action_release(action)
    var height := get_viewport().get_visible_rect().size.y * 0.11
    shot = create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
    shot.tween_property(bars[0], "offset_bottom", height, 0.35)
    shot.tween_property(bars[1], "offset_top", -height, 0.35)
    if not death:
        shot.tween_callback(func(): fade_battle(true)).set_delay(0.35)
    shot.parallel().tween_method(func(t: float): camera.global_position = follow_point.lerp(_boss_position(boss), t), 0.0, 1.0, 0.75)
    shot.chain().tween_callback(func():
        framed_boss = boss
        framed.call())

func _boss_position(boss: Node2D) -> Vector2:
    return Vector2(clampf(boss.global_position.x, 640.0, 7552.0), boss.global_position.y - 135.0)

func _process(_delta: float) -> void:
    if is_instance_valid(framed_boss):
        camera.global_position = _boss_position(framed_boss)

func end(returned: Callable) -> void:
    if not active: return
    if shot: shot.kill()
    framed_boss = null
    shot = create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
    shot.tween_property(camera, "global_position", follow_point, 0.65)
    shot.tween_property(bars[0], "offset_bottom", 0.0, 0.5)
    shot.tween_property(bars[1], "offset_top", 0.0, 0.5)
    shot.chain().tween_callback(func():
        _restore()
        returned.call())

func _restore() -> void:
    if not active: return
    active = false
    if is_instance_valid(lan_match):
        lan_match.set_cinematic_active(false)
    framed_boss = null
    bars[0].offset_bottom = 0.0
    bars[1].offset_top = 0.0
    for node in saved_modes:
        if is_instance_valid(node): node.process_mode = saved_modes[node]
    for node in saved_visibility:
        if is_instance_valid(node): node.visible = saved_visibility[node]
    saved_modes.clear()
    saved_visibility.clear()
    stage.cinematic_camera = false
    stage.remove_meta("stage_cinematic_subject")
    stage.perception_overlay.show()
    follow.make_current()
    camera.enabled = false
    if is_instance_valid(lan_match):
        lan_match.update_party_presentation()

func stop(keep_wave_end := false) -> void:
    if shot: shot.kill()
    if music_fade: music_fade.kill()
    _restore()
    title.hide()
    forest.stop()
    battle.stop()
    ambience.stop()
    wave_active.stop()
    _stop_wave_opening()
    if not keep_wave_end:
        wave_end.stop()
