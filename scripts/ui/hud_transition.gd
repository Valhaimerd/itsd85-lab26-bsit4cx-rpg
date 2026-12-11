extends CanvasLayer

signal finished

const CLOSE_SECONDS := 0.18
const OPEN_SECONDS := 0.50
const MAX_FADE_STEP := 1.0 / 30.0
const CHANGE_FLOW := "res://assets/audio/ui/change_flow.wav"

var active := false
var blackout: ColorRect
var cue: AudioStreamPlayer

func _ready() -> void:
    process_mode = Node.PROCESS_MODE_ALWAYS
    layer = 120
    blackout = ColorRect.new()
    blackout.color = Color(0, 0, 0, 0)
    blackout.mouse_filter = Control.MOUSE_FILTER_STOP
    blackout.hide()
    add_child(blackout)
    blackout.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

    cue = AudioStreamPlayer.new()
    cue.stream = load(CHANGE_FLOW)
    cue.bus = "SFX"
    cue.volume_db = -5.0
    add_child(cue)

func run(change: Callable) -> bool:
    if active or not change.is_valid():
        return false
    active = true
    blackout.show()
    await _fade_to(1.0, CLOSE_SECONDS)
    if change.is_valid():
        cue.play()
        await change.call()
    # Draw the new screen under full black before starting its reveal.
    if DisplayServer.get_name() != "headless":
        await RenderingServer.frame_post_draw
    await _fade_to(0.0, OPEN_SECONDS)
    blackout.hide()
    active = false
    finished.emit()
    return true

func change_scene_to(path: String, initialize := Callable()) -> void:
    run(func():
        var tree := get_tree()
        if not initialize.is_valid():
            if tree.change_scene_to_file(path) == OK:
                await tree.scene_changed
            return
        var packed := load(path) as PackedScene
        if packed == null:
            return
        var next := packed.instantiate()
        initialize.call(next)
        if tree.change_scene_to_node(next) == OK:
            await tree.scene_changed
        else:
            next.free()
    )

func _fade_to(alpha: float, seconds: float) -> void:
    var start := blackout.color.a
    var elapsed := 0.0
    var last_frame := Time.get_ticks_usec()
    while elapsed < seconds:
        await get_tree().process_frame
        var now := Time.get_ticks_usec()
        # A slow frame must not skip the rest of the fade.
        var step := minf(float(now - last_frame) / 1_000_000.0, MAX_FADE_STEP)
        last_frame = now
        elapsed = minf(seconds, elapsed + step)
        blackout.color.a = lerpf(start, alpha, smoothstep(0.0, seconds, elapsed))

func _input(_event: InputEvent) -> void:
    if active:
        get_viewport().set_input_as_handled()
