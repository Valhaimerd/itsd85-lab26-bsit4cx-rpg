extends Node

const HUD_SCENE := preload("res://tests/hud_candidate_preview_20261116/preview.tscn")
const OVERLAY_SCENE := preload("res://scenes/ui/in_game/InGameOverlay.tscn")
const CAPTURE_DIR := "res://tests/in_game_overlay_20261117/"
var hud: Control
var overlay: CanvasLayer
var launcher: Button
var sample_quits: Array[String] = []
var modifier_acks := 0
var testing := false
var sample: Array[Dictionary] = [
    {"id": "preview_a", "name": "Example A", "description": "Illustrative modifier"},
    {"id": "preview_b", "name": "Example B", "description": "Illustrative modifier"},
    {"id": "preview_c", "name": "Example C", "description": "Illustrative modifier"}
]

func _ready() -> void:
    testing = OS.get_cmdline_user_args().has("--combined-smoke")
    hud = HUD_SCENE.instantiate()
    add_child(hud)
    overlay = OVERLAY_SCENE.instantiate()
    overlay.show_launcher = false
    overlay.settings_path = "user://overlay_test_%d.cfg" % Time.get_ticks_usec() if testing else "user://overlay_combined_preview.cfg"
    add_child(overlay)
    overlay.overlay_changed.connect(on_overlay_changed)
    overlay.quit_requested.connect(func(role: String): sample_quits.append(role))
    overlay.modifier_reveal_closed.connect(func(): modifier_acks += 1)
    launcher = Button.new()
    launcher.name = "HUDMenuHitArea"
    launcher.position = Vector2(245, 16)
    launcher.size = Vector2(98, 46)
    launcher.tooltip_text = "Open menu"
    for key in ["normal", "hover", "pressed", "focus"]:
        launcher.add_theme_stylebox_override(key, StyleBoxEmpty.new())
    launcher.pressed.connect(overlay.open_menu)
    hud.hud.add_child(launcher)
    assert(overlay.configure_session("host"))
    assert(overlay.set_modifiers(sample, 3))
    if testing:
        smoke.call_deferred()

func on_overlay_changed(is_open: bool) -> void:
    if is_open:
        for id in hud.pointer_owners.keys():
            hud.end_pointer(id)
    hud.set_process_input(not is_open)
    hud.set_process_unhandled_input(not is_open)

func button_named(words: String) -> Button:
    for node in overlay.find_children("*", "Button", true, false):
        if node.text == words and node.is_visible_in_tree():
            return node
    return null

func click(control: Control) -> void:
    var point := control.get_global_rect().get_center()
    var motion := InputEventMouseMotion.new()
    motion.position = point
    get_viewport().push_input(motion, true)
    var down := InputEventMouseButton.new()
    down.button_index = MOUSE_BUTTON_LEFT
    down.position = point
    down.pressed = true
    get_viewport().push_input(down, true)
    var up := InputEventMouseButton.new()
    up.button_index = MOUSE_BUTTON_LEFT
    up.position = point
    up.pressed = false
    get_viewport().push_input(up, true)

func capture(name_value: String) -> bool:
    await RenderingServer.frame_post_draw
    return get_viewport().get_texture().get_image().save_png(CAPTURE_DIR + name_value + ".png") == OK

func fail(reason: String) -> void:
    push_error("COMBINED_UI_CHECK failed: " + reason)
    get_tree().paused = false
    if FileAccess.file_exists(overlay.settings_path):
        DirAccess.remove_absolute(ProjectSettings.globalize_path(overlay.settings_path))
    get_tree().quit(1)

func smoke() -> void:
    # Keep this test running while the game tree is paused.
    process_mode = Node.PROCESS_MODE_ALWAYS
    await get_tree().process_frame
    if not overlay.configure_session("solo"):
        fail("solo configuration"); return
    if overlay.set_modifiers(sample, 3):
        fail("solo accepted multiplayer modifiers"); return
    click(launcher)
    await get_tree().process_frame
    if overlay.current_view != "menu" or not get_tree().paused or hud.is_processing_input():
        fail("HUD menu did not pause solo or block HUD input"); return
    if not await capture("solo_menu_1280x720"):
        fail("solo menu capture"); return
    var options := button_named("Options")
    if options == null:
        fail("missing Options button"); return
    click(options)
    await get_tree().process_frame
    if overlay.current_view != "audio" or overlay.music_slider == null or overlay.sound_slider == null:
        fail("audio screen while paused"); return
    overlay.music_slider.value = 0.0
    if not AudioServer.is_bus_mute(AudioServer.get_bus_index("Music")):
        fail("music zero did not mute"); return
    overlay.music_slider.value = 0.37
    var config := ConfigFile.new()
    if config.load(overlay.settings_path) != OK or not is_equal_approx(float(config.get_value("audio", "Music")), 0.37):
        fail("saved audio value"); return
    AudioServer.set_bus_volume_linear(AudioServer.get_bus_index("Music"), 1.0)
    overlay.restore_audio()
    if not is_equal_approx(AudioServer.get_bus_volume_linear(AudioServer.get_bus_index("Music")), 0.37):
        fail("audio restore"); return
    if not await capture("audio_1280x720"):
        fail("audio capture"); return
    click(button_named("Back"))
    await get_tree().process_frame
    click(button_named("Resume"))
    await get_tree().process_frame
    if get_tree().paused or not hud.is_processing_input():
        fail("resume did not unpause or restore HUD input"); return
    if not overlay.configure_session("host"):
        fail("host configuration"); return
    if not overlay.set_modifiers(sample, 3):
        fail("host modifier data"); return
    if overlay.set_modifiers(sample, 4):
        fail("modifier count did not match party size"); return
    click(launcher)
    await get_tree().process_frame
    if get_tree().paused or hud.is_processing_input():
        fail("online menu paused or failed to block local HUD input"); return
    click(button_named("Quit Stage"))
    await get_tree().process_frame
    if overlay.current_view != "confirm":
        fail("quit confirmation"); return
    click(button_named("Quit Stage"))
    await get_tree().process_frame
    if sample_quits != ["host"]:
        fail("host quit signal"); return
    click(button_named("Cancel"))
    await get_tree().process_frame
    click(button_named("Resume"))
    await get_tree().process_frame
    var duplicate: Array[Dictionary] = [{"id": "x", "name": "A", "description": "A"}, {"id": "x", "name": "B", "description": "B"}]
    if overlay.set_modifiers(duplicate, 2) or overlay.modifier_data.size() != 3:
        fail("invalid modifier results changed existing data"); return
    overlay.show_modifiers()
    overlay.close_overlay()
    if overlay.current_view != "modifiers" or modifier_acks != 0:
        fail("modifier reveal skipped before display"); return
    await get_tree().create_timer(0.8, true).timeout
    if not overlay.reveal_done or get_tree().paused or hud.is_processing_input():
        fail("modifier reveal completion or online behavior"); return
    if not await capture("modifiers_1280x720"):
        fail("modifiers capture"); return
    click(button_named("Continue"))
    await get_tree().process_frame
    if modifier_acks != 1 or not hud.is_processing_input():
        fail("modifier acknowledgment or HUD restoration"); return
    overlay.show_modifiers()
    await get_tree().create_timer(0.8, true).timeout
    click(button_named("Continue"))
    await get_tree().process_frame
    if modifier_acks != 1:
        fail("modifier acknowledgement repeated"); return
    for size in [Vector2i(960, 540), Vector2i(1024, 768)]:
        DisplayServer.window_set_size(size)
        await get_tree().create_timer(0.4, true).timeout
        overlay.open_menu()
        await get_tree().process_frame
        if not await capture("menu_%dx%d" % [size.x, size.y]):
            fail("resized menu capture"); return
        overlay.close_overlay()
    print("COMBINED_UI_CHECK solo_pause=pass online_continues=pass hud_input_block=pass audio_persistence=pass quit_signal=pass modifiers_validation_and_reveal=pass")
    if FileAccess.file_exists(overlay.settings_path):
        DirAccess.remove_absolute(ProjectSettings.globalize_path(overlay.settings_path))
    get_tree().quit(0)
