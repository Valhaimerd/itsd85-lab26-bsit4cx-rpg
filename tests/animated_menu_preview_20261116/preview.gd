extends Node2D

# Isolated visual test. All original approved source files remain unchanged.
const ROOT := "C:/Users/Valhaimerd/Desktop/resources/icons and layouts/UI Assets/Main Menu/"
const CAPTURE_DIR := "res://tests/animated_menu_preview_20261116/captures/"
const MAGE_FPS := 3.0
const MAGE_SEQUENCE := [0, 0, 1, 2, 3, 3, 4, 5, 6, 7, 7, 0]
const FIRE_FPS := 8.0
const CANVAS := Vector2(1672.0, 941.0)
var art_root: Node2D
var mage: Sprite2D
var fireplace: Sprite2D
var light: PointLight2D
var eyes: Array[Sprite2D] = []
var eye_phases_seen := {}
var elapsed := 0.0
var capture_index := 0
var capture_times := [0.4, 1.2, 2.3, 4.0, 5.4]
var capture_mode := false
var last_mage_frame := -1
var last_fire_frame := -1
var mage_seen := {}
var fire_seen := {}
var min_energy := 10.0
var max_energy := 0.0

func load_texture(path: String) -> ImageTexture:
    var img := Image.load_from_file(path)
    assert(img != null and not img.is_empty(), "Failed to read approved source: " + path)
    return ImageTexture.create_from_image(img)

func make_sprite(texture: Texture2D, position_value: Vector2, scale_value: float) -> Sprite2D:
    var sprite := Sprite2D.new()
    sprite.texture = texture
    sprite.centered = false
    sprite.position = position_value
    sprite.scale = Vector2.ONE * scale_value
    sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    art_root.add_child(sprite)
    return sprite

func frame_region(frame: int, width: int, height: int, columns: int, rows: int) -> Rect2:
    # Integer boundaries preserve the complete source and its order without resampling.
    var col := frame % columns
    var row := int(frame / columns)
    var x0 := int(floor(float(col * width) / columns))
    var x1 := int(floor(float((col + 1) * width) / columns))
    var y0 := int(floor(float(row * height) / rows))
    var y1 := int(floor(float((row + 1) * height) / rows))
    return Rect2(x0, y0, x1 - x0, y1 - y0)

func _ready() -> void:
    capture_mode = OS.get_cmdline_user_args().has("--capture")
    DisplayServer.window_set_title("Animated Menu — Layer Preview")
    art_root = Node2D.new()
    art_root.name = "ApprovedLayersPreview"
    add_child(art_root)
    get_viewport().size_changed.connect(_resize_art)
    _resize_art()

    var forest := make_sprite(load_texture(ROOT + "Forest/Menu Forest Base Source.png"), Vector2.ZERO, 1.0)
    forest.name = "Forest"
    var eye_tex := load_texture(ROOT + "Monster Eyes/GENERATE_MENU_MONSTER_EYES.png")
    # Approximate locations and relative sizes from the user's annotated forest.
    var eye_targets := [Vector2(86, 242), Vector2(610, 286), Vector2(863, 335), Vector2(1150, 374)]
    var eye_scales := [0.30, 0.33, 0.29, 0.25]
    for i in range(eye_targets.size()):
        var eye_scale: float = eye_scales[i]
        var e := make_sprite(eye_tex, eye_targets[i] - Vector2(271, 354) * eye_scale, eye_scale)
        e.name = "MonsterEyes%d" % i
        e.region_enabled = true
        e.region_rect = Rect2(0, 0, 543, 724)
        eyes.append(e)

    # Reduce the prop uniformly while keeping its tip at the same ground contact.
    var staff := make_sprite(load_texture(ROOT + "Fire Mage/GENERATE_FIREMAGE_STAFF_MENUPROP.png"), Vector2(209, 498), 0.15)
    staff.name = "SeparateStaff"
    mage = make_sprite(load_texture(ROOT + "Fire Mage/GENERATE_FIREMAGE_UNARMED_MENUSIT_V2.png"), Vector2(216, 410), 0.66)
    mage.name = "SeatedMage"
    mage.modulate = Color(0.94, 0.94, 0.94, 1.0)
    mage.region_enabled = true
    # A small foreground tuft hides the staff tip without modifying the artwork.
    var grass := Polygon2D.new()
    grass.name = "StaffGrass"
    grass.position = Vector2(329, 716)
    grass.color = Color.html("665d31")
    grass.polygon = PackedVector2Array([Vector2(-15, 7), Vector2(-12, 1), Vector2(-10, -2), Vector2(-6, 3), Vector2(-5, -3), Vector2(-3, -7), Vector2(0, 3), Vector2(3, 5), Vector2(5, -3), Vector2(7, -5), Vector2(9, 3), Vector2(14, 0), Vector2(12, 8)])
    art_root.add_child(grass)
    fireplace = make_sprite(load_texture(ROOT + "Campfire and Embers/GENERATE_MENU_FIREPLACE.png"), Vector2(462, 499), 0.58)
    fireplace.name = "Fireplace"
    fireplace.region_enabled = true
    fireplace.z_index = 1

    var embers := CPUParticles2D.new()
    embers.name = "Embers"
    var ember_atlas := AtlasTexture.new()
    ember_atlas.atlas = load_texture(ROOT + "Campfire and Embers/GENERATE_MENU_EMBER.png")
    # Rendering-only region trims faint transparent padding; source is unmodified.
    ember_atlas.region = Rect2(706, 446, 124, 132)
    embers.texture = ember_atlas
    embers.position = Vector2(590, 580)
    embers.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
    embers.emission_rect_extents = Vector2(36, 8)
    embers.amount = 14
    embers.lifetime = 3.0
    embers.preprocess = 3.0
    embers.direction = Vector2(0, -1)
    embers.spread = 12.0
    embers.initial_velocity_min = 15.0
    embers.initial_velocity_max = 30.0
    embers.gravity = Vector2(0, -1)
    embers.local_coords = true
    embers.scale_amount_min = 0.05
    embers.scale_amount_max = 0.09
    var ramp := Gradient.new()
    ramp.set_color(0, Color(1, 1, 1, 1))
    ramp.set_color(1, Color(1, 1, 1, 0))
    ramp.add_point(0.55, Color(1, 1, 1, 1))
    embers.color_ramp = ramp
    embers.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    art_root.add_child(embers)
    embers.emitting = true

    # Runtime-generated light is not a raster edit and does not alter source art.
    var gradient := Gradient.new()
    gradient.set_color(0, Color(1, 1, 1, 0.38))
    gradient.set_color(1, Color(1, 1, 1, 0))
    var light_tex := GradientTexture2D.new()
    light_tex.width = 384
    light_tex.height = 384
    light_tex.fill = GradientTexture2D.FILL_RADIAL
    light_tex.fill_from = Vector2(0.5, 0.5)
    light_tex.fill_to = Vector2(1.0, 0.5)
    light_tex.gradient = gradient
    light = PointLight2D.new()
    light.name = "Firelight"
    light.texture = light_tex
    light.color = Color(1.0, 0.48, 0.18, 1.0)
    light.position = Vector2(590, 640)
    light.texture_scale = 1.5
    light.energy = 0.14
    art_root.add_child(light)
    print("PREVIEW_READY canvas=", get_viewport_rect().size, " scale=", art_root.scale.x, " mage_source=1774x887 fire_source=1774x887")

func _resize_art() -> void:
    var view := get_viewport_rect().size
    var scale_value: float = minf(view.x / CANVAS.x, view.y / CANVAS.y)
    art_root.scale = Vector2.ONE * scale_value
    art_root.position = (view - CANVAS * scale_value) * 0.5

func _process(delta: float) -> void:
    if mage == null or fireplace == null:
        return
    elapsed += delta
    var mage_frame: int = MAGE_SEQUENCE[int(floor(elapsed * MAGE_FPS)) % MAGE_SEQUENCE.size()]
    var fire_frame := int(floor(elapsed * FIRE_FPS)) % 8
    mage.region_rect = frame_region(mage_frame, 1774, 887, 4, 2)
    fireplace.region_rect = frame_region(fire_frame, 1774, 887, 4, 2)
    mage_seen[mage_frame] = true
    fire_seen[fire_frame] = true
    if mage_frame != last_mage_frame:
        print("MAGE_FRAME ", mage_frame)
        last_mage_frame = mage_frame
    if fire_frame != last_fire_frame:
        print("FIRE_FRAME ", fire_frame)
        last_fire_frame = fire_frame
    for i in range(eyes.size()):
        var cycle: float = fposmod(elapsed + i * 1.3, 4.7 + i * 0.31)
        var phase := 0
        if cycle < 0.10:
            phase = 1
        elif cycle < 0.20:
            phase = 2
        elif cycle < 0.30:
            phase = 3
        eyes[i].region_rect = Rect2(phase * 543, 0, 543, 724)
        eye_phases_seen["%d:%d" % [i, phase]] = true
    light.energy = 0.14 + 0.025 * sin(elapsed * 6.0) + 0.012 * sin(elapsed * 10.5)
    min_energy = minf(min_energy, light.energy)
    max_energy = maxf(max_energy, light.energy)
    if capture_mode and capture_index < capture_times.size() and elapsed >= capture_times[capture_index]:
        await RenderingServer.frame_post_draw
        var image := get_viewport().get_texture().get_image()
        if image != null and not image.is_empty():
            var path := CAPTURE_DIR + "preview_v3_%02d.png" % capture_index
            var err := image.save_png(path)
            print("CAPTURE ", path, " err=", err, " elapsed=", elapsed)
        else:
            print("CAPTURE_UNAVAILABLE elapsed=", elapsed)
        capture_index += 1
    if capture_mode and elapsed >= 5.8:
        print("PREVIEW_CHECK mage_unique=", mage_seen.size(), " fire_unique=", fire_seen.size(), " eye_instances=", eyes.size(), " eye_instance_phases=", eye_phases_seen.size(), "/", eyes.size() * 4, " light_energy_range=", min_energy, "..", max_energy)
        get_tree().quit()
