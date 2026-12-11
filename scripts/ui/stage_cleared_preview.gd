extends Control

signal action_requested(action: String)

const DESIGN_SIZE := Vector2(1280, 720)
@export var failed := false
@export var next_available := false
var map_available := false
var party_mode := false
var party_host := false
@export var stage_name := ""
@export var preview_mode := false
var canvas: Control
var notice: Label

func _ready() -> void:
    mouse_filter = Control.MOUSE_FILTER_STOP
    var shade := ColorRect.new()
    shade.name = "BlurAndDim"
    shade.color = Color.WHITE
    var shader := Shader.new()
    shader.code = "shader_type canvas_item; uniform sampler2D screen_texture : hint_screen_texture, filter_linear_mipmap; void fragment() { vec3 scene = textureLod(screen_texture, SCREEN_UV, 3.0).rgb; COLOR = vec4(scene * 0.48, 1.0); }"
    var material := ShaderMaterial.new()
    material.shader = shader
    shade.material = material
    shade.mouse_filter = Control.MOUSE_FILTER_STOP
    add_child(shade)
    shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

    canvas = Control.new()
    canvas.size = DESIGN_SIZE
    canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(canvas)
    var panel := TextureRect.new()
    panel.name = "ResultsPanel"
    panel.texture = _atlas("res://assets/ui/results/results_panel_source.png", Rect2(77, 120, 1599, 648))
    panel.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    panel.stretch_mode = TextureRect.STRETCH_SCALE
    panel.position = Vector2(190, 183)
    panel.size = Vector2(900, 365)
    panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
    canvas.add_child(panel)

    var crest := TextureRect.new()
    crest.name = "OutcomeCrest"
    crest.texture = _atlas("res://assets/ui/results/failed_crest_source.png", Rect2(195, 20, 900, 1184)) if failed else _atlas("res://assets/ui/results/cleared_crest_source.png", Rect2(447, 80, 879, 703))
    crest.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    crest.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    crest.position = Vector2(555, 199)
    crest.size = Vector2(170, 128)
    crest.mouse_filter = Control.MOUSE_FILTER_IGNORE
    canvas.add_child(crest)
    var heading := Label.new()
    heading.name = "Outcome"
    heading.text = "STAGE FAILED" if failed else "STAGE CLEARED"
    heading.position = Vector2(250, 330)
    heading.size = Vector2(780, 44)
    heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    heading.add_theme_font_size_override("font_size", 34)
    heading.add_theme_color_override("font_color", Color("e5c4a6") if failed else Color("ffe1aa"))
    canvas.add_child(heading)
    var stage := Label.new()
    stage.name = "StageName"
    stage.text = stage_name
    stage.position = Vector2(290, 376)
    stage.size = Vector2(700, 30)
    stage.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    stage.add_theme_font_size_override("font_size", 19)
    stage.add_theme_color_override("font_color", Color("ffe1aa"))
    canvas.add_child(stage)
    var skin := _skin("res://assets/ui/shared/leather_button.png", Rect2i(133, 142, 1907, 436), Vector2i(381, 87), Vector2(19, 16))
    for i in range(3):
        var button := Button.new()
        preload("res://scripts/ui/ui_sound.gd").bind_button(button)
        button.name = ["Retry", "Map" if map_available else "Next", "Menu"][i]
        button.text = button.name
        button.position = Vector2(290 + i * 240, 424)
        button.size = Vector2(220, 60)
        button.add_theme_font_size_override("font_size", 23)
        if party_mode and i == 1:
            button.text = "Return to Lobby"
        elif party_mode and i == 2:
            button.text = "Leave Party"
            if not party_host:
                button.position.x = 530
        if party_mode and not party_host and i < 2:
            button.hide()
        button.add_theme_color_override("font_color", Color("ffe1aa"))
        for state in ["normal", "hover", "pressed"]:
            button.add_theme_stylebox_override(state, skin)
        if button.name == "Next" and not next_available:
            button.disabled = true
            var disabled_skin := skin.duplicate() as StyleBoxTexture
            disabled_skin.modulate_color = Color(0.43, 0.43, 0.43)
            button.add_theme_stylebox_override("disabled", disabled_skin)
            button.add_theme_color_override("font_disabled_color", Color("ae9c87"))
        var action := button.name
        button.pressed.connect(func():
            action_requested.emit(action)
            if preview_mode:
                notice.text = "Preview only — no stage transition is connected."
        )
        canvas.add_child(button)
    notice = Label.new()
    notice.position = Vector2(260, 494)
    notice.size = Vector2(760, 30)
    notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    notice.add_theme_font_size_override("font_size", 16)
    notice.add_theme_color_override("font_color", Color("ffe1aa"))
    canvas.add_child(notice)
    get_viewport().size_changed.connect(_layout)
    _layout()

func _layout() -> void:
    var view := get_viewport_rect().size
    var factor := minf(view.x / DESIGN_SIZE.x, view.y / DESIGN_SIZE.y)
    canvas.scale = Vector2.ONE * factor
    canvas.position = (view - DESIGN_SIZE * factor) / 2.0

func _atlas(path: String, area: Rect2) -> AtlasTexture:
    var atlas := AtlasTexture.new()
    atlas.atlas = load(path)
    atlas.region = area
    return atlas

func _skin(path: String, area: Rect2i, dimensions: Vector2i, margins: Vector2) -> StyleBoxTexture:
    var image := (load(path) as Texture2D).get_image().get_region(area)
    image.resize(dimensions.x, dimensions.y, Image.INTERPOLATE_LANCZOS)
    var style := StyleBoxTexture.new()
    style.texture = ImageTexture.create_from_image(image)
    style.texture_margin_left = margins.x
    style.texture_margin_right = margins.x
    style.texture_margin_top = margins.y
    style.texture_margin_bottom = margins.y
    style.set_content_margin_all(0)
    return style
