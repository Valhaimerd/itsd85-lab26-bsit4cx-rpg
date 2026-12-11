extends RefCounted

const DEFAULT_PATH := "user://bebu_ui_settings.cfg"
const MIN_FPS := 30
const MAX_FPS := 120
const DEFAULT_FPS := 120
const MIN_HUD_OPACITY := 0.25
const MAX_HUD_OPACITY := 1.0
const DEFAULT_HUD_OPACITY := 0.70
const HUD_OPACITY_STEP := 0.01
const MIN_CONTROL_SIZE := 0.85
const MAX_CONTROL_SIZE := 1.15
const DEFAULT_CONTROL_SIZE := 1.0

static func load_settings(path: String) -> ConfigFile:
    var config := ConfigFile.new()
    if config.load(path) != OK:
        config.clear()
    return config

static func read_max_fps(config: ConfigFile) -> int:
    return int(clampf(_read_number(config, "video", "max_fps", DEFAULT_FPS), MIN_FPS, MAX_FPS))

static func read_hud_opacity(config: ConfigFile) -> float:
    return clampf(_read_number(config, "ui", "hud_opacity", DEFAULT_HUD_OPACITY), MIN_HUD_OPACITY, MAX_HUD_OPACITY)

static func read_control_size(config: ConfigFile) -> float:
    return clampf(_read_number(config, "ui", "control_size", DEFAULT_CONTROL_SIZE), MIN_CONTROL_SIZE, MAX_CONTROL_SIZE)

static func save_value(path: String, section: String, key: String, value: Variant) -> Error:
    var config := ConfigFile.new()
    var load_error := config.load(path)
    if load_error != OK and load_error != ERR_FILE_NOT_FOUND:
        return load_error
    config.set_value(section, key, value)
    return config.save(path)

static func format_percent(value: float) -> String:
    return "%d%%" % roundi(value * 100.0)

static func _read_number(config: ConfigFile, section: String, key: String, fallback: float) -> float:
    var value: Variant = config.get_value(section, key, fallback)
    if (value is int or value is float) and is_finite(float(value)):
        return float(value)
    return fallback
