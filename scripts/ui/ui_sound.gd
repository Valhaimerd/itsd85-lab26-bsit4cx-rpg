extends Node

const CLICK := preload("res://assets/audio/ui/click.wav")
var player: AudioStreamPlayer

func _ready() -> void:
    process_mode = Node.PROCESS_MODE_ALWAYS
    if AudioServer.get_bus_index("SFX") < 0:
        AudioServer.add_bus()
        var index := AudioServer.bus_count - 1
        AudioServer.set_bus_name(index, "SFX")
        var settings := ConfigFile.new()
        settings.load("user://bebu_ui_settings.cfg")
        var volume := clampf(float(settings.get_value("audio", "SFX", 1.0)), 0.0, 1.0)
        AudioServer.set_bus_volume_linear(index, maxf(volume, 0.0001))
        AudioServer.set_bus_mute(index, volume <= 0.0)
    player = AudioStreamPlayer.new()
    player.bus = "SFX"
    player.stream = CLICK
    player.process_mode = Node.PROCESS_MODE_ALWAYS
    add_child(player)

func play_click() -> void:
    player.play()

static func bind_button(button: BaseButton) -> void:
    button.pressed.connect(func():
        if not button.disabled:
            _play(button)
    )

static func bind_slider(slider: Slider) -> void:
    slider.drag_ended.connect(func(changed: bool):
        if changed and slider.editable:
            _play(slider)
    )
    var keyboard := {"active": false, "start": 0.0}
    slider.gui_input.connect(func(event: InputEvent):
        if not slider.editable or not (event is InputEventKey or event is InputEventJoypadButton):
            return
        if not (event.is_action("ui_left") or event.is_action("ui_right") or event.is_action("ui_up") or event.is_action("ui_down")):
            return
        if event.is_pressed() and not keyboard.active:
            keyboard.active = true
            keyboard.start = slider.value
        elif event.is_released() and keyboard.active:
            keyboard.active = false
            if not is_equal_approx(keyboard.start, slider.value):
                _play(slider)
    )

static func _play(control: Control) -> void:
    var audio := control.get_node_or_null("/root/UISound")
    if audio:
        audio.play_click()
