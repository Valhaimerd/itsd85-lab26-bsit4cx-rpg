extends CanvasLayer

const HUD_LAYOUT := preload("res://scripts/ui/hud/warrior_skill_hud.gd")
const WAVE_POLE_HEIGHT := 87.0
const WAVE_ART_SCALE := 500.0 / 2172.0
const WAVE_CONTENT_SHIFT := WAVE_POLE_HEIGHT * WAVE_ART_SCALE

var boss: Area2D
var panel: Control
var hud_tint: Control
var title: Label
var detail: Label
var hp: ProgressBar
var stun: ProgressBar
var hp_text: Label
var boss_background: TextureRect
var wave_background: TextureRect
var portrait: TextureRect
var bar_bezel: TextureRect
var stun_left := 0.0
var boss_mode := false
var wave := 1
var wave_total := 10
var wave_remaining := 10
var token := 0
var transition: Tween
var boss_fade: Tween
var external_mode := false
var tracked_boss: Node
var tracked_monster: Node
var presentation_only := false
var stage_bound := false
var stage_boss := false
var boss_fill: StyleBoxFlat
var wave_fill: StyleBoxFlat
var source_background: StyleBoxFlat
var stage_wave_fill: StyleBoxFlat
var stage_wave_track: StyleBoxFlat
var pursuit_fill: StyleBoxFlat
var pursuit_track: StyleBoxFlat
var pursuit_label: Label
var wave_caption := ""

func show_stage_wave(caption: String, message: String, total: int, remaining: int,
        pursuit_seconds := -1, pursuing := false, wave_seconds := -1) -> void:
    if not stage_bound or stage_boss:
        stage_bound = true
        stage_boss = false
        boss_mode = false
        _wave("")
        hp.position.x = 42
        hp.size = Vector2(416, 16)
        hp_text.grow_vertical = Control.GROW_DIRECTION_BOTH
        hp_text.add_theme_font_size_override("font_size", 15)
    _show_pursuit(pursuit_seconds, pursuing)
    title.position.y = (53.0 if pursuit_label.visible else 60.0) - WAVE_CONTENT_SHIFT
    var bar_shift := (12.0 if pursuit_label.visible else 0.0) - WAVE_CONTENT_SHIFT
    bar_bezel.position.y = 86.0 + bar_shift
    hp.position.y = 94.0 + bar_shift
    wave_caption = caption
    title.text = _with_wave_time(caption, wave_seconds)
    hp.max_value = maxi(1, total)
    hp.value = remaining
    hp_text.text = message

func show_stage_boss(actor: Node, remaining: int, pursuit_seconds := -1, pursuing := false, wave_seconds := -1) -> void:
    if not stage_boss:
        hp_text.grow_vertical = Control.GROW_DIRECTION_END
        hp.add_theme_stylebox_override("background", source_background)
        show_selected_monster(actor, true)
        stage_bound = true
        stage_boss = true
        title.position.y = 22
        bar_bezel.position.y = 45
        bar_bezel.size.y = 32
        hp.position.y = 50
        hp.size.y = 22
        hp_text.add_theme_font_size_override("font_size", 16)
        detail.visible = true
        detail.position = Vector2(108, 73)
        detail.add_theme_font_size_override("font_size", 18)
    _show_pursuit(pursuit_seconds, pursuing)
    title.text = "LESHEN"
    hp.max_value = actor.max_health
    hp.value = actor.health
    hp_text.text = "%d / %d" % [int(actor.health), int(hp.max_value)]
    var count := "1 enemy remaining" if remaining == 1 else "%d enemies remaining" % remaining
    detail.text = _with_wave_time(count, wave_seconds)

func _with_wave_time(caption: String, seconds: int) -> String:
    if seconds < 0:
        return caption
    return "%s • %02d:%02d" % [caption, floori(seconds / 60.0), seconds % 60]

func _show_pursuit(seconds: int, pursuing: bool) -> void:
    pursuit_label.visible = seconds >= 0
    pursuit_label.position = Vector2(108, 91) if stage_boss else Vector2(40, 73 - WAVE_CONTENT_SHIFT)
    pursuit_label.size.x = 360 if stage_boss else 420
    pursuit_label.text = "Pursuit active" if pursuing else ("Pursuit in %ds" % seconds if seconds >= 0 else "")
    var color := Color("ffd5cc") if pursuing else Color("f5d5a2")
    if pursuit_label.get_theme_color("font_color") != color:
        pursuit_label.add_theme_color_override("font_color", color)
    var fill := pursuit_fill if pursuing else (boss_fill if stage_boss else stage_wave_fill)
    var track := pursuit_track if pursuing else (source_background if stage_boss else stage_wave_track)
    if hp.get_theme_stylebox("fill") != fill:
        hp.add_theme_stylebox_override("fill", fill)
    if hp.get_theme_stylebox("background") != track:
        hp.add_theme_stylebox_override("background", track)

# Game Terrain QA supplies the selected actor; the existing dummy mode is unchanged.
func show_selected_monster(actor: Node, is_leshen: bool) -> void:
    external_mode = true
    pursuit_label.hide()
    tracked_monster = actor
    tracked_boss = actor if is_leshen else null
    token += 1
    boss_mode = is_leshen and is_instance_valid(actor)
    if not boss_mode:
        wave_total = 1
        wave_remaining = 1 if is_instance_valid(actor) else 0
        _wave("Wave active")
        return
    _layout()
    title.position = Vector2(104,38)
    title.size = Vector2(370,22)
    bar_bezel.position = Vector2(108,62)
    bar_bezel.size = Vector2(360,24)
    hp.position = Vector2(116,67)
    hp.size = Vector2(344,14)
    hp_text.add_theme_font_size_override("font_size",10)
    boss_background.visible = true
    wave_background.visible = false
    portrait.visible = true
    hp.visible = true
    hp.add_theme_stylebox_override("fill", boss_fill)
    detail.visible = false
    stun.visible = false
    _animate()

func _ready() -> void:
    layer = 11
    if not presentation_only:
        boss = preload("res://scripts/warrior_test_enemy.gd").new()
        boss.name = "DummyBoss"
        boss.position = Vector2(980, 560)
        boss.collision_layer = 4
        boss.collision_mask = 0
        boss.visible = false
        boss.monitorable = false
        get_parent().add_child.call_deferred(boss)
        boss.defeated.connect(_boss_defeated)
    else:
        external_mode = true
    panel = Control.new()
    panel.size = Vector2(500, 167)
    panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
    hud_tint = Control.new()
    hud_tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
    set_hud_opacity(preload("res://scripts/ui/ui_settings.gd").DEFAULT_HUD_OPACITY)
    add_child(hud_tint)
    hud_tint.add_child(panel)
    boss_background = _image(load("res://assets/ui/hud/Leshen Boss Panel Top Attached Source.png"), Vector2.ZERO, Vector2(500,500.0 * 724.0 / 2172.0))
    var wave_art := AtlasTexture.new()
    wave_art.atlas = load("res://assets/ui/hud/Wave Panel Hanging Source.png")
    wave_art.region = Rect2(0, WAVE_POLE_HEIGHT, 2172, 724 - WAVE_POLE_HEIGHT)
    wave_background = _image(wave_art, Vector2.ZERO, wave_art.region.size * WAVE_ART_SCALE)
    portrait = _image(load("res://assets/ui/hud/Leshen Boss Portrait Source.png"), Vector2(24,36), Vector2(62,62))
    portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    portrait.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
    title = _label(Vector2(104,48),Vector2(370,22),16)
    var bezel_atlas := AtlasTexture.new()
    bezel_atlas.atlas = load("res://assets/ui/hud/Bar Bezel Source.png")
    bezel_atlas.region = Rect2(65,295,2040,135)
    bar_bezel = _image(bezel_atlas, Vector2(108,72), Vector2(360,24))
    bar_bezel.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
    hp = ProgressBar.new()
    hp.position = Vector2(116,77)
    hp.size = Vector2(344,14)
    hp.show_percentage = false
    var background := StyleBoxFlat.new()
    source_background = background
    background.bg_color = Color("201712")
    hp.add_theme_stylebox_override("background", background)
    boss_fill = StyleBoxFlat.new()
    boss_fill.bg_color = Color("a8333b")
    wave_fill = StyleBoxFlat.new()
    wave_fill.bg_color = Color("a66b36")
    stage_wave_fill = StyleBoxFlat.new()
    stage_wave_fill.bg_color = Color("ac6e37")
    stage_wave_fill.border_color = Color("d59e60")
    stage_wave_fill.border_width_top = 1
    stage_wave_fill.set_corner_radius_all(3)
    stage_wave_track = background.duplicate()
    stage_wave_track.set_corner_radius_all(3)
    pursuit_fill = stage_wave_fill.duplicate()
    pursuit_fill.bg_color = Color("a33638")
    pursuit_fill.border_color = Color("e37a65")
    pursuit_track = stage_wave_track.duplicate()
    pursuit_track.bg_color = Color("3b181b")
    panel.add_child(hp)
    hp.size = Vector2(344,14)
    hp_text = Label.new()
    hp.add_child(hp_text)
    hp_text.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    hp_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    hp_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    hp_text.add_theme_font_size_override("font_size",10)
    hp_text.add_theme_color_override("font_outline_color",Color.BLACK)
    hp_text.add_theme_constant_override("outline_size",3)
    stun = ProgressBar.new()
    stun.position = Vector2(116,88)
    stun.size = Vector2(344,7)
    stun.show_percentage = false
    stun.add_theme_stylebox_override("background",background)
    var grey := StyleBoxFlat.new()
    grey.bg_color = Color("999b9c")
    stun.add_theme_stylebox_override("fill",grey)
    panel.add_child(stun)
    stun.size = Vector2(344,7)
    detail = _label(Vector2(104,80),Vector2(370,23),14)
    pursuit_label = _label(Vector2(40,73),Vector2(420,23),18)
    pursuit_label.hide()
    var viewport := get_viewport()
    viewport.size_changed.connect(_layout)
    tree_exiting.connect(viewport.size_changed.disconnect.bind(_layout), CONNECT_ONE_SHOT)
    _layout()
    if presentation_only:
        hide()
    else:
        _wave("Wave 1 starting")

func set_hud_opacity(opacity: float) -> void:
    hud_tint.modulate.a = opacity

func prepare_presentation() -> void:
    if transition and transition.is_valid():
        transition.kill()
    panel.modulate.a = 1.0
    show()

func _image(texture: Texture2D, at: Vector2, dimensions: Vector2) -> TextureRect:
    var image := TextureRect.new()
    image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    image.texture = texture
    image.position = at
    image.size = dimensions
    image.stretch_mode = TextureRect.STRETCH_SCALE
    image.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    image.mouse_filter = Control.MOUSE_FILTER_IGNORE
    panel.add_child(image)
    return image

func _label(at: Vector2, dimensions: Vector2, font_size: int) -> Label:
    var label := Label.new()
    label.position = at
    label.size = dimensions
    label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    label.add_theme_font_size_override("font_size",font_size)
    label.add_theme_color_override("font_color",Color("f5d5a2"))
    label.add_theme_color_override("font_outline_color",Color.BLACK)
    label.add_theme_constant_override("outline_size",3)
    label.mouse_filter = Control.MOUSE_FILTER_IGNORE
    panel.add_child(label)
    return label

func _layout() -> void:
    var view := get_viewport().get_visible_rect()
    _apply_panel_layout(HUD_LAYOUT.viewport_safe_rect(view))

func _apply_panel_layout(safe: Rect2) -> void:
    if not safe.has_area() or not is_instance_valid(panel):
        return
    var info_scale := HUD_LAYOUT.information_scale(safe)
    var lane_left := safe.position.x + 414.0 * info_scale
    var lane_right := safe.end.x - 156.0 * info_scale
    var scale_factor := minf(info_scale, (lane_right - lane_left) / panel.size.x)
    var width := panel.size.x * scale_factor
    panel.scale = Vector2.ONE * scale_factor
    var top_inset := 4.0 * info_scale if boss_mode else 0.0
    panel.position = Vector2(clampf(safe.get_center().x - width * 0.5, lane_left, lane_right - width), safe.position.y + top_inset)

func _input(event: InputEvent) -> void:
    if external_mode: return
    if not event is InputEventKey or not event.pressed or event.echo:
        return
    if event.physical_keycode == KEY_B:
        if boss_mode: boss.receive_test_hit(boss.health)
        else: _start_boss()
    elif event.physical_keycode == KEY_N and boss_mode:
        boss.receive_test_hit(250000)
    elif event.physical_keycode == KEY_L and boss_mode:
        stun_left = 3.0
    elif event.physical_keycode == KEY_M and not boss_mode:
        _next_wave()
    elif event.physical_keycode == KEY_G and not boss_mode:
        set_wave_remaining(wave_remaining - 1)

func _start_boss() -> void:
    token += 1
    boss_mode = true
    _layout()
    stun_left = 0.0
    boss.reset_fixture()
    boss.visible = true
    boss.monitorable = true
    _fade_boss(1.0)
    title.text = "DUMMY BOSS"
    title.position = Vector2(104,38)
    title.size = Vector2(370,22)
    bar_bezel.position = Vector2(108,62)
    bar_bezel.size = Vector2(360,24)
    hp.position = Vector2(116,67)
    hp.size = Vector2(344,14)
    hp_text.add_theme_font_size_override("font_size",10)
    boss_background.visible = true
    wave_background.visible = false
    portrait.visible = true
    hp.visible = true
    hp.add_theme_stylebox_override("fill", boss_fill)
    detail.visible = false
    _animate()

func _boss_defeated() -> void:
    if not boss_mode: return
    boss_mode = false
    boss.monitorable = false
    stun_left = 0.0
    token += 1
    var current := token
    title.text = "BOSS DEFEATED"
    hp.visible = false
    stun.visible = false
    detail.visible = true
    detail.text = "Returning to wave"
    _animate()
    _fade_boss(0.0)
    await get_tree().create_timer(1.0).timeout
    if is_inside_tree() and token == current and not boss_mode:
        _wave("Wave %d active" % wave)

func _next_wave() -> void:
    token += 1
    var current := token
    set_wave_remaining(0)
    _animate()
    await get_tree().create_timer(1.0).timeout
    if is_inside_tree() and token == current and not boss_mode:
        wave += 1
        wave_remaining = wave_total
        _wave("Wave %d starting" % wave)

func set_wave_remaining(count: int) -> void:
    wave_remaining = clampi(count, 0, wave_total)
    if not boss_mode:
        _update_wave_bar()

func _update_wave_bar() -> void:
    hp.max_value = wave_total
    hp.value = wave_remaining
    hp_text.text = "%d enemies remaining" % wave_remaining
    title.text = "WAVE %d%s" % [wave, "  •  CLEARED" if wave_remaining == 0 else ""]

func _wave(message: String) -> void:
    _layout()
    title.text = "WAVE %d" % wave
    title.position = Vector2(30,60 - WAVE_CONTENT_SHIFT)
    title.size = Vector2(440,22)
    bar_bezel.position = Vector2(30,86 - WAVE_CONTENT_SHIFT)
    bar_bezel.size = Vector2(440,32)
    hp.position = Vector2(38,91 - WAVE_CONTENT_SHIFT)
    hp.size = Vector2(424,22)
    hp_text.add_theme_font_size_override("font_size",14)
    boss_background.visible = false
    wave_background.visible = true
    portrait.visible = false
    detail.visible = false
    hp.visible = true
    hp.add_theme_stylebox_override("fill", wave_fill)
    _update_wave_bar()
    stun.visible = false
    _animate()
    if message.ends_with("starting"):
        var current := token
        await get_tree().create_timer(1.5).timeout
        if is_inside_tree() and token == current and not boss_mode:
            _update_wave_bar()

func _animate() -> void:
    if transition and transition.is_running(): transition.kill()
    panel.modulate.a = 0.0
    transition = create_tween()
    transition.tween_property(panel,"modulate:a",1.0,0.35)

func _fade_boss(target: float) -> void:
    if boss_fade and boss_fade.is_running(): boss_fade.kill()
    boss_fade = create_tween()
    boss_fade.tween_property(boss,"modulate:a",target,0.5)
    if target == 0.0:
        boss_fade.tween_callback(func(): boss.visible = false)

func _process(delta: float) -> void:
    if stage_bound:
        return
    if external_mode:
        if boss_mode and is_instance_valid(tracked_boss):
            title.text = "LESHEN"
            hp.max_value = tracked_boss.max_health
            hp.value = tracked_boss.health
            hp_text.text = "%d / %d" % [int(tracked_boss.health), int(hp.max_value)]
        elif not boss_mode:
            set_wave_remaining(1 if is_instance_valid(tracked_monster) and tracked_monster.alive else 0)
        return
    if boss_mode and is_instance_valid(boss):
        title.text = "DUMMY BOSS  •  SLOWED" if boss.slow_left > 0.0 else "DUMMY BOSS"
        stun_left = maxf(0.0,stun_left-delta)
        hp.max_value = boss.MAX_HEALTH
        hp.value = boss.health
        hp_text.text = "%d / %d" % [int(boss.health), int(hp.max_value)]
        stun.visible = stun_left > 0.0
        stun.max_value = 3.0
        stun.value = stun_left
