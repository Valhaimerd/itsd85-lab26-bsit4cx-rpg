extends ColorRect

# Shared screen-space display; gameplay owns timing and completion.
const FADE_SECONDS := 0.7
const FILL_COLOR := Color("e5a653")
const COMPLETE_COLOR := Color("69d879")

var track: ColorRect
var fill: ColorRect
var skill_icon: TextureRect
var fading := false
var retired := true
var fade_tween: Tween

func _ready() -> void:
    position = Vector2(502.2, 589)
    scale = Vector2(1.3, 1.3)
    size = Vector2(212, 14)
    color = Color("aa804b")
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    visible = false
    track = ColorRect.new()
    track.position = Vector2(2, 2)
    track.size = Vector2(208, 10)
    track.color = Color("2c1a19")
    track.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(track)
    fill = ColorRect.new()
    fill.size = Vector2(0, 10)
    fill.color = FILL_COLOR
    fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
    track.add_child(fill)
    var icon_frame := ColorRect.new()
    icon_frame.position = Vector2(-30, -5)
    icon_frame.size = Vector2(24, 24)
    icon_frame.color = Color("513527")
    icon_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(icon_frame)
    skill_icon = TextureRect.new()
    skill_icon.position = Vector2(2, 2)
    skill_icon.size = Vector2(20, 20)
    skill_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    skill_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    skill_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    skill_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
    icon_frame.add_child(skill_icon)

func begin_progress(icon: Texture2D) -> void:
    if is_instance_valid(fade_tween):
        fade_tween.kill()
    skill_icon.texture = icon
    fill.size.x = 0.0
    fill.color = FILL_COLOR
    modulate.a = 1.0
    fading = false
    retired = false
    visible = true

func update_progress(value: float) -> void:
    if fading or retired:
        return
    var amount := clampf(value, 0.0, 1.0)
    fill.size.x = track.size.x * amount
    if amount >= 1.0:
        fill.color = COMPLETE_COLOR

func finish_progress(value: float, completed: bool) -> void:
    if fading or retired:
        return
    update_progress(1.0 if completed else value)
    _start_fade()

func _start_fade() -> void:
    fading = true
    fade_tween = create_tween()
    fade_tween.tween_property(self, "modulate:a", 0.0, FADE_SECONDS)
    fade_tween.tween_callback(func():
        visible = false
        retired = true
        fading = false
    )
