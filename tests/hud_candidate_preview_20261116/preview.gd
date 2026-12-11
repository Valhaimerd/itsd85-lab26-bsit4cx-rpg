extends Control

# Preview only: atlas regions trim transparent padding without changing source PNGs.
const WORKSPACE := "C:/Users/Valhaimerd/Desktop/resources/"
const HUD_ART := "res://assets/ui/hud/"
const CANVAS := Vector2(1280, 720)
const HUD_OPACITY := 0.70
const ACTION_SIZE := Vector2(78, 78)
const SKILL_ARC_CENTER := Vector2(1165, 625)
const SKILL_ARC_RADIUS := 200.0
const ART := {
    "party": ["Player and Party Panel Source.png", Rect2(307, 148, 1327, 513)],
    "action": ["Action Control Frame Source.png", Rect2(158, 165, 938, 922)],
    "joystick": ["Joystick Base Source.png", Rect2(171, 170, 912, 908)],
    "thumb": ["Joystick Thumb Source.png", Rect2(471, 480, 321, 321)],
    "encounter": ["Boss and Wave Panel Source.png", Rect2(37, 204, 2100, 309)],
    "bar": ["Bar Bezel Source.png", Rect2(71, 300, 2031, 125)],
    "status": ["Status Effect Slot Source.png", Rect2(325, 317, 612, 613)],
    "menu": ["Menu Button Source.png", Rect2(130, 166, 1513, 553)],
    "cancel": ["Cancel Skill X Source.png", Rect2(444, 202, 647, 625)]
}
const ICONS := "icons and layouts/Skills/Icons/"
var art: Dictionary = {}
var canvas: Control
var hud: Control
var boss_content: Control
var wave_content: Control
var stun_content: Control
var movement_joystick: TextureRect
var action_frames: Array[TextureRect] = []
var action_states: Array[Dictionary] = []
var party_rows: Array[Dictionary] = []
var status_rows: Array[Dictionary] = []
var joystick_bases: Dictionary = {}
var joystick_thumbs: Dictionary = {}
var pointer_owners: Dictionary = {}
var joystick_owners: Dictionary = {}
var aim_layer: Control
var aim_line: Line2D
var aim_tip: Line2D
var cancel_group: Control
var aim_start := Vector2.ZERO
var aim_pointer := -9999
var revive_ring: Line2D
var party_demo_state := 0
var boss_stunned := true
var skill_demo_state := 0
var status_demo_compact := false
var revive_demo_step := 0
var font: SystemFont

func load_texture(path: String, region := Rect2()) -> Texture2D:
    var image := Image.load_from_file(path)
    assert(image != null and not image.is_empty(), "Preview source not found: " + path)
    var texture := ImageTexture.create_from_image(image)
    if region.size == Vector2.ZERO:
        return texture
    var atlas := AtlasTexture.new()
    atlas.atlas = texture
    atlas.region = region
    return atlas

func picture(parent: Node, texture: Texture2D, pos: Vector2, dimensions: Vector2) -> TextureRect:
    var node := TextureRect.new()
    node.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    node.texture = texture
    node.position = pos
    node.size = dimensions
    node.stretch_mode = TextureRect.STRETCH_SCALE
    node.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    node.mouse_filter = Control.MOUSE_FILTER_IGNORE
    parent.add_child(node)
    return node

func text_label(parent: Node, words: String, pos: Vector2, dimensions: Vector2, font_size: int, alignment := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
    var node := Label.new()
    node.text = words
    node.position = pos
    node.size = dimensions
    node.horizontal_alignment = alignment
    node.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    node.add_theme_font_override("font", font)
    node.add_theme_font_size_override("font_size", font_size)
    node.add_theme_color_override("font_color", Color("f7dfb5"))
    node.add_theme_color_override("font_outline_color", Color("181319"))
    node.add_theme_constant_override("outline_size", 3)
    node.mouse_filter = Control.MOUSE_FILTER_IGNORE
    parent.add_child(node)
    return node

func solid(parent: Node, color: Color, pos: Vector2, dimensions: Vector2) -> ColorRect:
    var node := ColorRect.new()
    node.color = color
    node.position = pos
    node.size = dimensions
    node.mouse_filter = Control.MOUSE_FILTER_IGNORE
    parent.add_child(node)
    return node

func sample_bar(parent: Node, pos: Vector2, dimensions: Vector2, amount: float, fill: Color) -> void:
    picture(parent, art["bar"], pos, dimensions)
    var inset := Vector2(dimensions.x * 0.026, dimensions.y * 0.29)
    solid(parent, fill, pos + inset, Vector2((dimensions.x - 2.0 * inset.x) * amount, dimensions.y * 0.42))

func make_aim_indicator() -> void:
    # Demonstration only: no projectile, collision, target or cast is created.
    var pointer := Node2D.new()
    pointer.position = Vector2(640, 360)
    canvas.add_child(pointer)
    for endpoints in [[Vector2(-7, 0), Vector2(7, 0)], [Vector2(0, -7), Vector2(0, 7)]]:
        var stroke := Line2D.new()
        stroke.width = 2.0
        stroke.default_color = Color(0.98, 0.86, 0.64, HUD_OPACITY)
        stroke.points = PackedVector2Array(endpoints)
        pointer.add_child(stroke)
    aim_layer = Control.new()
    aim_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
    canvas.add_child(aim_layer)
    var fire_idle := load_texture(WORKSPACE + "character definitions/Fire Mage/Idle/RENDERED_FIREMAGE_STAFF_IDLE_COLOR_V2.png", Rect2(0, 0, 64, 64))
    picture(aim_layer, fire_idle, Vector2(510, 395), Vector2(80, 80))
    aim_line = Line2D.new()
    aim_line.width = 3.0
    aim_line.modulate = Color(1, 1, 1, HUD_OPACITY)
    aim_line.default_color = Color("f6d188")
    aim_layer.add_child(aim_line)
    aim_tip = Line2D.new()
    aim_tip.width = 3.0
    aim_tip.modulate = Color(1, 1, 1, HUD_OPACITY)
    aim_tip.default_color = Color("f6d188")
    aim_layer.add_child(aim_tip)
    text_label(aim_layer, "AIM EXAMPLE", Vector2(496, 370), Vector2(116, 20), 13, HORIZONTAL_ALIGNMENT_CENTER)
    aim_layer.visible = false

func _ready() -> void:
    font = SystemFont.new()
    font.font_names = PackedStringArray(["Georgia", "Times New Roman", "serif"])
    for key in ART:
        var spec: Array = ART[key]
        art[key] = load_texture(HUD_ART + spec[0], spec[1])
    print("HUD_ASSETS_LOADED ", art.size(), "/9")
    canvas = Control.new()
    canvas.name = "PreviewCanvas"
    canvas.size = CANVAS
    canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(canvas)
    picture(canvas, load_texture(WORKSPACE + "icons and layouts/UI Assets/Main Menu/Forest/Menu Forest Base Source.png"), Vector2.ZERO, CANVAS)
    solid(canvas, Color(0, 0, 0, 0.28), Vector2.ZERO, CANVAS)
    make_aim_indicator()
    hud = Control.new()
    hud.name = "HudElements"
    hud.size = CANVAS
    hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
    hud.modulate = Color(1, 1, 1, HUD_OPACITY)
    canvas.add_child(hud)
    make_party()
    make_encounter()
    make_statuses()
    # Green mark from the user's annotated preview is the joystick center.
    make_joystick(Vector2(135, 440), false)
    make_joystick(Vector2(1080, 540), true)
    var weapon_pos := SKILL_ARC_CENTER - Vector2(SKILL_ARC_RADIUS, 0) - ACTION_SIZE / 2.0
    var dash_pos := weapon_pos + Vector2(-100, 25)
    var revive_pos := dash_pos + Vector2(-85, 0)
    make_action(revive_pos, "Dash and Revival Icons/Revival.png", "REVIVE", "", true)
    make_action(dash_pos, "Dash and Revival Icons/Dash.png", "DASH", "3.0", false)
    # Fireball is the Fire Mage's weapon skill; the other three follow tier order.
    var skills := ["Fire Mage/Fireball.png", "Fire Mage/Fire Breath.png", "Fire Mage/Meteor.png", "Fire Mage/Wall of Flames.png"]
    var cooldowns := ["", "7.2", "9.5", "12.6"]
    for i in range(skills.size()):
        var angle := PI + (PI / 2.0) * float(i) / 3.0
        var center := SKILL_ARC_CENTER + Vector2(cos(angle), sin(angle)) * SKILL_ARC_RADIUS
        make_action(center - ACTION_SIZE / 2.0, skills[i], "", cooldowns[i], false)
    cancel_group = Control.new()
    cancel_group.mouse_filter = Control.MOUSE_FILTER_IGNORE
    hud.add_child(cancel_group)
    picture(cancel_group, art["action"], Vector2(864, 168), Vector2(82, 82))
    picture(cancel_group, art["cancel"], Vector2(881, 185), Vector2(48, 48))
    text_label(cancel_group, "Cancel Skill", Vector2(834, 140), Vector2(144, 23), 18, HORIZONTAL_ALIGNMENT_CENTER)
    cancel_group.visible = false
    make_vignette()
    get_viewport().size_changed.connect(layout_preview)
    layout_preview()
    set_encounter(true)
    if OS.get_cmdline_user_args().has("--hud-smoke"):
        smoke.call_deferred()

func layout_preview() -> void:
    var view := get_viewport_rect().size
    var factor := minf(view.x / CANVAS.x, view.y / CANVAS.y)
    canvas.scale = Vector2.ONE * factor
    canvas.position = (view - CANVAS * factor) * 0.5

func make_party() -> void:
    var portrait_paths := [
        "character definitions/Fire Mage/Idle/RENDERED_FIREMAGE_STAFF_IDLE_COLOR_V2.png",
        "character definitions/Frost Mage/Idle/RENDERED_FROSTMAGE_STAFF_IDLE.png",
        "character definitions/Arcane Mage/Idle/RENDERED_ARCANEMAGE_STAFF_IDLE_V18.png",
        "character definitions/Warrior/Idle/RENDERED_WARRIOR_DOUBLEAXE_IDLE.png"
    ]
    var names := ["P1  Fire", "P2  Frost", "P3  Arcane", "P4  Warrior"]
    var values := ["312.0 / 386.0", "298.0 / 298.0", "DOWN 8s", "340.0 / 340.0"]
    var ratios := [0.81, 1.0, 0.0, 1.0]
    for i in range(4):
        var pos := Vector2(10, 10 + i * 94)
        picture(hud, art["party"], pos, Vector2(220, 85))
        # Illustrative head crop from the first frame of each approved idle.
        var portrait := load_texture(WORKSPACE + portrait_paths[i], Rect2(10, 10, 43, 34))
        var face := picture(hud, portrait, pos + Vector2(13, 11), Vector2(59, 51))
        if i == 2:
            face.modulate = Color(0.55, 0.55, 0.55)
        text_label(hud, names[i], pos + Vector2(84, 7), Vector2(128, 22), 17)
        var value := text_label(hud, values[i], pos + Vector2(84, 31), Vector2(129, 20), 15)
        var health := solid(hud, Color("bb2730"), pos + Vector2(84, 58), Vector2(119 * ratios[i], 8))
        var shield := solid(hud, Color("65b5db"), pos + Vector2(90, 72), Vector2(72, 4))
        var shield_label := text_label(hud, "S", pos + Vector2(79, 67), Vector2(10, 12), 10)
        health.visible = i != 2
        shield.visible = i == 0
        shield_label.visible = i == 0
        party_rows.append({"value": value, "health": health, "shield": shield, "shield_label": shield_label, "portrait": face})
    picture(hud, art["menu"], Vector2(245, 16), Vector2(98, 46))
    text_label(hud, "≡  Menu", Vector2(252, 20), Vector2(84, 36), 18, HORIZONTAL_ALIGNMENT_CENTER)

func make_encounter() -> void:
    picture(hud, art["encounter"], Vector2(356, 10), Vector2(632, 92))
    boss_content = Control.new()
    boss_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
    hud.add_child(boss_content)
    text_label(boss_content, "BOSS  •  LESHEN", Vector2(377, 15), Vector2(240, 23), 20)
    text_label(boss_content, "46,800 / 58,000", Vector2(749, 15), Vector2(214, 23), 19, HORIZONTAL_ALIGNMENT_RIGHT)
    sample_bar(boss_content, Vector2(380, 44), Vector2(582, 17), 0.80, Color("c52b39"))
    stun_content = Control.new()
    stun_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
    boss_content.add_child(stun_content)
    text_label(stun_content, "STUN 6.4s", Vector2(380, 67), Vector2(105, 20), 15)
    sample_bar(stun_content, Vector2(485, 68), Vector2(360, 13), 0.46, Color("65b5db"))
    wave_content = Control.new()
    wave_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
    hud.add_child(wave_content)
    # Illustrative example: one completed wave of four, not a gameplay counter.
    text_label(wave_content, "WAVE  2 / 4", Vector2(380, 17), Vector2(270, 26), 22)
    text_label(wave_content, "Enemies remaining: 8", Vector2(670, 17), Vector2(284, 26), 18, HORIZONTAL_ALIGNMENT_RIGHT)
    text_label(wave_content, "CLEARED 1/4", Vector2(380, 64), Vector2(105, 20), 14)
    sample_bar(wave_content, Vector2(485, 67), Vector2(360, 13), 0.25, Color("c79953"))

func set_encounter(boss: bool) -> void:
    boss_content.visible = boss
    wave_content.visible = not boss

func set_party_sample(index: int, state: String, hp: float = 0.0, max_hp: float = 1.0, shielded: bool = false) -> void:
    # Data-driven display only: never changes or simulates combat state.
    var row: Dictionary = party_rows[index]
    var alive := state == "alive"
    row.health.visible = alive
    row.shield.visible = alive and shielded
    row.shield_label.visible = alive and shielded
    row.portrait.modulate = Color.WHITE if alive else Color(0.55, 0.55, 0.55)
    if alive:
        row.value.text = "%.1f / %.1f" % [hp, max_hp]
        row.health.size.x = 119.0 * clampf(hp / maxf(max_hp, 0.001), 0.0, 1.0)
    else:
        var labels := {"downed": "DOWN 8s", "ghost": "GHOST", "eliminated": "ELIMINATED"}
        row.value.text = labels.get(state, "UNKNOWN")

func set_boss_stunned(stunned: bool) -> void:
    boss_stunned = stunned
    stun_content.visible = stunned

func make_statuses() -> void:
    var samples := ["Fire Mage/Fireball.png", "Fire Mage/Scorching Flames.png", "Fire Mage/Wall of Flames.png", "Dash and Revival Icons/Revival.png", "Fire Mage/Fire Breath.png", "Fire Mage/Meteor.png", "Dash and Revival Icons/Dash.png", "Fire Mage/Fireball.png"]
    for i in range(8):
        var pos := Vector2(1130 + (i % 2) * 68, 8 + int(i / 2) * 68)
        var frame := picture(hud, art["status"], pos, Vector2(60, 60))
        var icon := picture(hud, load_texture(WORKSPACE + ICONS + samples[i]), pos + Vector2(8, 8), Vector2(44, 44))
        var overflow := text_label(hud, "", pos + Vector2(4, 5), Vector2(52, 48), 22, HORIZONTAL_ALIGNMENT_CENTER)
        var timer := text_label(hud, "8s", pos + Vector2(8, 42), Vector2(44, 15), 12, HORIZONTAL_ALIGNMENT_RIGHT)
        status_rows.append({"frame": frame, "icon": icon, "overflow": overflow, "timer": timer})
    set_status_sample(9)

func set_status_sample(count: int) -> void:
    # The first icon is a timed example; remaining examples are untimed.
    for i in range(status_rows.size()):
        var row: Dictionary = status_rows[i]
        var visible := i < mini(count, 8)
        var overflow := count > 8 and i == 7
        row.frame.visible = visible
        row.icon.visible = visible and not overflow
        row.overflow.visible = visible and overflow
        row.overflow.text = "+%d" % (count - 7) if overflow else ""
        row.timer.visible = visible and not overflow and i == 0

func make_joystick(pos: Vector2, attack: bool) -> void:
    var base := picture(hud, art["joystick"], pos, Vector2(170, 170))
    if not attack:
        movement_joystick = base
    var thumb := picture(hud, art["thumb"], pos + Vector2(63, 63), Vector2(44, 44))
    var key := "attack" if attack else "move"
    joystick_bases[key] = base
    joystick_thumbs[key] = thumb
    if attack:
        text_label(hud, "ATK", pos + Vector2(55, 122), Vector2(60, 23), 15, HORIZONTAL_ALIGNMENT_CENTER)

func make_action(pos: Vector2, icon_path: String, caption: String, cooldown: String, revive: bool) -> void:
    var frame := picture(hud, art["action"], pos, ACTION_SIZE)
    action_frames.append(frame)
    var inset := Vector2(9, 9)
    var icon := picture(hud, load_texture(WORKSPACE + ICONS + icon_path), pos + inset, ACTION_SIZE - inset * 2.0)
    if not caption.is_empty():
        text_label(hud, caption, pos + Vector2(-3, -23), Vector2(ACTION_SIZE.x + 6, 20), 15, HORIZONTAL_ALIGNMENT_CENTER)
    var state_bg := solid(hud, Color(0, 0, 0, 0.66), pos + Vector2(7, ACTION_SIZE.y - 21), Vector2(ACTION_SIZE.x - 14, 16))
    var state_text := text_label(hud, "", pos + Vector2(9, ACTION_SIZE.y - 23), Vector2(ACTION_SIZE.x - 18, 19), 14, HORIZONTAL_ALIGNMENT_RIGHT)
    action_states.append({"icon": icon, "background": state_bg, "label": state_text, "state": "ready"})
    set_action_sample(action_states.size() - 1, "cooldown" if not cooldown.is_empty() else "ready", cooldown)
    if revive:
        revive_ring = Line2D.new()
        revive_ring.width = 3.5
        revive_ring.default_color = Color("f4ca76")
        hud.add_child(revive_ring)
        set_revive_sample(0.63)

func set_action_sample(index: int, state: String, remaining: String = "") -> void:
    var row: Dictionary = action_states[index]
    row.state = state
    row.background.visible = state != "ready"
    row.label.visible = state != "ready"
    row.icon.modulate = Color(0.45, 0.45, 0.45) if state == "unavailable" else Color.WHITE
    var labels := {"ready": "", "cooldown": remaining + "s", "aiming": "AIM", "casting": "CAST", "unavailable": "LOCK"}
    row.label.text = labels.get(state, "")

func set_revive_sample(progress: float) -> void:
    revive_ring.clear_points()
    var amount := clampf(progress, 0.0, 1.0)
    revive_ring.visible = amount > 0.0
    var center := action_frames[0].position + ACTION_SIZE / 2.0
    for i in range(33):
        var angle := -PI / 2.0 + TAU * amount * float(i) / 32.0
        revive_ring.add_point(center + Vector2(cos(angle), sin(angle)) * (ACTION_SIZE.x / 2.0 - 4.0))

func begin_pointer(id: int, point: Vector2) -> void:
    if pointer_owners.has(id):
        return
    for key in ["move", "attack"]:
        var base: TextureRect = joystick_bases[key]
        if not joystick_owners.has(key) and base.get_rect().has_point(point):
            pointer_owners[id] = key
            joystick_owners[key] = id
            move_pointer(id, point)
            return
    if aim_pointer == -9999 and action_states[2].state == "ready" and action_frames[2].get_rect().has_point(point):
        pointer_owners[id] = "fireball"
        aim_pointer = id
        aim_start = point
        aim_layer.visible = true
        cancel_group.visible = true
        set_action_sample(2, "aiming")
        move_pointer(id, point)

func move_pointer(id: int, point: Vector2) -> void:
    if not pointer_owners.has(id):
        return
    var key: String = pointer_owners[id]
    if key == "move" or key == "attack":
        var base: TextureRect = joystick_bases[key]
        var thumb: TextureRect = joystick_thumbs[key]
        var center := base.position + base.size / 2.0
        thumb.position = center + (point - center).limit_length(58.0) - thumb.size / 2.0
    elif key == "fireball":
        var offset := point - aim_start
        var direction := offset.normalized() if offset.length() > 5.0 else Vector2.RIGHT
        var origin := Vector2(575, 424)
        var endpoint := origin + direction * 220.0
        var side := Vector2(-direction.y, direction.x)
        aim_line.points = PackedVector2Array([origin, endpoint])
        aim_tip.points = PackedVector2Array([endpoint - direction * 14.0 + side * 8.0, endpoint, endpoint - direction * 14.0 - side * 8.0])
        var over_cancel := Rect2(Vector2(864, 168), Vector2(82, 82)).has_point(point)
        aim_line.default_color = Color("f45e5e") if over_cancel else Color("f6d188")
        aim_tip.default_color = aim_line.default_color

func end_pointer(id: int) -> void:
    if not pointer_owners.has(id):
        return
    var key: String = pointer_owners[id]
    pointer_owners.erase(id)
    if key == "move" or key == "attack":
        var base: TextureRect = joystick_bases[key]
        var thumb: TextureRect = joystick_thumbs[key]
        thumb.position = base.position + (base.size - thumb.size) / 2.0
        joystick_owners.erase(key)
    elif key == "fireball":
        aim_pointer = -9999
        aim_layer.visible = false
        cancel_group.visible = false
        set_action_sample(2, "ready")

func canvas_point(position: Vector2) -> Vector2:
    return canvas.get_global_transform().affine_inverse() * position

func _input(event: InputEvent) -> void:
    # Separate pointer IDs let both joysticks be dragged at the same time.
    if event is InputEventScreenTouch:
        if event.pressed:
            begin_pointer(event.index, canvas_point(event.position))
        else:
            end_pointer(event.index)
    elif event is InputEventScreenDrag:
        move_pointer(event.index, canvas_point(event.position))
    elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
        if event.pressed:
            begin_pointer(-1, canvas_point(event.position))
        else:
            end_pointer(-1)
    elif event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
        move_pointer(-1, canvas_point(event.position))

func make_vignette() -> void:
    var overlay := ColorRect.new()
    overlay.position = Vector2.ZERO
    overlay.size = CANVAS
    overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var shader := Shader.new()
    shader.code = "shader_type canvas_item; void fragment() { float e = max(abs(UV.x - 0.5) * 2.0, abs(UV.y - 0.5) * 2.0); COLOR = vec4(0.0, 0.0, 0.0, smoothstep(0.62, 1.2, e) * 0.24); }"
    var material := ShaderMaterial.new()
    material.shader = shader
    overlay.material = material
    canvas.add_child(overlay)

func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventKey and event.pressed and not event.echo:
        if event.keycode == KEY_1:
            set_encounter(true)
        elif event.keycode == KEY_2:
            set_encounter(false)
        elif event.keycode == KEY_3:
            var states := ["ghost", "eliminated", "alive", "downed"]
            set_party_sample(2, states[party_demo_state % states.size()], 175.0, 250.0)
            party_demo_state += 1
        elif event.keycode == KEY_4:
            set_boss_stunned(not boss_stunned)
        elif event.keycode == KEY_5:
            var states := ["aiming", "casting", "cooldown", "unavailable", "ready"]
            set_action_sample(2, states[skill_demo_state % states.size()], "5.8")
            skill_demo_state += 1
        elif event.keycode == KEY_6:
            status_demo_compact = not status_demo_compact
            set_status_sample(2 if status_demo_compact else 9)
        elif event.keycode == KEY_7:
            revive_demo_step = (revive_demo_step + 1) % 5
            set_revive_sample(float(revive_demo_step) / 4.0)

func send_test_touch(id: int, point: Vector2, pressed: bool) -> void:
    var event := InputEventScreenTouch.new()
    event.index = id
    event.position = canvas.get_global_transform() * point
    event.pressed = pressed
    get_viewport().push_input(event, true)

func send_test_drag(id: int, point: Vector2) -> void:
    var event := InputEventScreenDrag.new()
    event.index = id
    event.position = canvas.get_global_transform() * point
    get_viewport().push_input(event, true)

func send_test_mouse(point: Vector2, pressed: bool) -> void:
    var event := InputEventMouseButton.new()
    event.button_index = MOUSE_BUTTON_LEFT
    event.pressed = pressed
    event.position = canvas.get_global_transform() * point
    get_viewport().push_input(event, true)

func send_test_mouse_drag(point: Vector2) -> void:
    var event := InputEventMouseMotion.new()
    event.button_mask = MOUSE_BUTTON_MASK_LEFT
    event.position = canvas.get_global_transform() * point
    get_viewport().push_input(event, true)

func smoke() -> void:
    assert(art.size() == 9 and action_frames.size() == 6)
    assert(is_equal_approx(hud.modulate.a, HUD_OPACITY))
    assert(movement_joystick.position + movement_joystick.size / 2.0 == Vector2(220, 525))
    for frame in action_frames:
        assert(frame.size == ACTION_SIZE)
    var chord := 2.0 * SKILL_ARC_RADIUS * sin(PI / 12.0)
    for i in range(2, 6):
        var center := action_frames[i].position + ACTION_SIZE / 2.0
        assert(absf(center.distance_to(SKILL_ARC_CENTER) - SKILL_ARC_RADIUS) < 0.01)
        if i > 2:
            assert(absf(center.distance_to(action_frames[i - 1].position + ACTION_SIZE / 2.0) - chord) < 0.01)
    for i in range(1, 3):
        assert(action_frames[i].position.x > action_frames[i - 1].position.x)
        assert(not action_frames[i].get_rect().intersects(action_frames[i - 1].get_rect()))
        assert(action_frames[i].position.distance_to(action_frames[i - 1].position) < 105.0)
    var swipe_clearance := CANVAS.y - (action_frames[2].position.y + ACTION_SIZE.y)
    var last_skill_clearance := CANVAS.x - (action_frames[5].position.x + ACTION_SIZE.x)
    assert(swipe_clearance >= 50.0 and last_skill_clearance >= 50.0)
    for state in ["ghost", "eliminated", "downed"]:
        set_party_sample(2, state)
        assert(not party_rows[2].health.visible and not party_rows[2].shield.visible)
    set_party_sample(2, "alive", 50.0, 100.0, true)
    assert(party_rows[2].health.visible and party_rows[2].shield.visible and is_equal_approx(party_rows[2].health.size.x, 59.5))
    set_party_sample(2, "downed")
    for state in ["aiming", "casting", "cooldown", "unavailable", "ready"]:
        set_action_sample(2, state, "5.8")
        assert(action_states[2].state == state and action_states[2].label.visible == (state != "ready"))
    set_status_sample(2)
    assert(status_rows[0].frame.visible and status_rows[0].timer.visible and not status_rows[1].timer.visible and not status_rows[2].frame.visible)
    set_status_sample(9)
    assert(status_rows[7].overflow.visible and status_rows[7].overflow.text == "+2")
    set_revive_sample(0.0)
    assert(not revive_ring.visible)
    set_revive_sample(0.63)
    assert(revive_ring.visible)
    set_boss_stunned(false)
    assert(not stun_content.visible)
    set_boss_stunned(true)
    assert(stun_content.visible)
    # Drive real ScreenTouch/ScreenDrag events through the viewport for two fingers.
    var move_center: Vector2 = joystick_bases["move"].position + joystick_bases["move"].size / 2.0
    var attack_center: Vector2 = joystick_bases["attack"].position + joystick_bases["attack"].size / 2.0
    var move_rest: Vector2 = joystick_thumbs["move"].position
    var attack_rest: Vector2 = joystick_thumbs["attack"].position
    send_test_touch(41, move_center, true)
    send_test_touch(42, attack_center, true)
    send_test_drag(41, move_center + Vector2(35, -25))
    send_test_drag(42, attack_center + Vector2(-32, -20))
    assert(joystick_owners.size() == 2 and joystick_thumbs["move"].position != move_rest and joystick_thumbs["attack"].position != attack_rest)
    send_test_touch(41, move_center, false)
    send_test_touch(42, attack_center, false)
    assert(joystick_owners.is_empty() and joystick_thumbs["move"].position == move_rest and joystick_thumbs["attack"].position == attack_rest)
    send_test_mouse(move_center, true)
    send_test_mouse_drag(move_center + Vector2(25, 20))
    assert(pointer_owners.has(-1) and joystick_thumbs["move"].position != move_rest)
    send_test_mouse(move_center, false)
    assert(not pointer_owners.has(-1) and joystick_thumbs["move"].position == move_rest)
    var fireball_center := action_frames[2].position + ACTION_SIZE / 2.0
    set_action_sample(2, "unavailable")
    send_test_touch(44, fireball_center, true)
    assert(aim_pointer == -9999 and not aim_layer.visible)
    send_test_touch(44, fireball_center, false)
    set_action_sample(2, "ready")
    await get_tree().create_timer(0.5).timeout
    await RenderingServer.frame_post_draw
    var error := get_viewport().get_texture().get_image().save_png("res://tests/hud_candidate_preview_20261116/boss_preview_v5.png")
    if error != OK:
        push_error("Boss screenshot failed: " + str(error))
        get_tree().quit(1)
        return
    send_test_touch(43, fireball_center, true)
    send_test_drag(43, fireball_center + Vector2(60, -80))
    assert(aim_pointer == 43 and aim_layer.visible and cancel_group.visible and action_states[2].state == "aiming")
    assert((aim_line.points[1] - aim_line.points[0]).normalized().dot(Vector2(60, -80).normalized()) > 0.999)
    await RenderingServer.frame_post_draw
    error = get_viewport().get_texture().get_image().save_png("res://tests/hud_candidate_preview_20261116/fireball_aim_preview.png")
    if error != OK:
        push_error("Aim screenshot failed: " + str(error))
        get_tree().quit(1)
        return
    send_test_drag(43, Vector2(900, 200))
    assert(aim_line.default_color.is_equal_approx(Color("f45e5e")))
    send_test_touch(43, Vector2(900, 200), false)
    assert(aim_pointer == -9999 and not aim_layer.visible and not cancel_group.visible and action_states[2].state == "ready")
    set_party_sample(2, "ghost")
    set_action_sample(2, "unavailable")
    set_status_sample(2)
    set_boss_stunned(false)
    set_revive_sample(0.25)
    await RenderingServer.frame_post_draw
    error = get_viewport().get_texture().get_image().save_png("res://tests/hud_candidate_preview_20261116/state_preview.png")
    if error != OK:
        push_error("State screenshot failed: " + str(error))
        get_tree().quit(1)
        return
    set_party_sample(2, "downed")
    set_action_sample(2, "ready")
    set_status_sample(9)
    set_boss_stunned(true)
    set_revive_sample(0.63)
    set_encounter(false)
    assert(wave_content.visible and not boss_content.visible)
    await RenderingServer.frame_post_draw
    error = get_viewport().get_texture().get_image().save_png("res://tests/hud_candidate_preview_20261116/wave_preview_v5.png")
    if error != OK:
        push_error("Wave screenshot failed: " + str(error))
        get_tree().quit(1)
        return
    for window_size in [Vector2i(960, 540), Vector2i(1024, 768)]:
        DisplayServer.window_set_size(window_size)
        await get_tree().create_timer(0.4).timeout
        layout_preview()
        send_test_touch(45, move_center, true)
        send_test_drag(45, move_center + Vector2(30, -15))
        assert(joystick_owners.get("move", -1) == 45 and joystick_thumbs["move"].position != move_rest)
        send_test_touch(45, move_center, false)
        assert(not joystick_owners.has("move") and joystick_thumbs["move"].position == move_rest)
        await RenderingServer.frame_post_draw
        var path := "res://tests/hud_candidate_preview_20261116/wave_v5_%dx%d.png" % [window_size.x, window_size.y]
        error = get_viewport().get_texture().get_image().save_png(path)
        if error != OK:
            push_error("Resized screenshot failed: " + str(error))
            get_tree().quit(1)
            return
        print("HUD_CAPTURE window=", window_size, " viewport=", get_viewport_rect().size)
    print("HUD_CHECK assets=9 equal_actions=6 action_size=", ACTION_SIZE, " arc=quarter_circle_even weapon_bottom_clearance=", swipe_clearance, " last_skill_right_clearance=", last_skill_clearance, " hud_opacity=0.70 party_action_status_revive_stun=PASS multitouch_and_mouse_joysticks=PASS fireball_aim_cancel=PASS boss_wave=PASS")
    get_tree().quit()
