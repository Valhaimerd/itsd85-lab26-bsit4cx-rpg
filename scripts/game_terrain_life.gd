extends Node

# QA-only lifetime; official solo defeat remains a stage failure.
const DOWNED_SECONDS := 30.0
const FADE_SECONDS := 1.0
var player: Node
var remaining := 0.0
var fade_elapsed := 0.0
var state := "alive"
var indicator: Label
var sprite_color := Color.WHITE

func _ready() -> void:
    process_physics_priority = -110
    indicator = Label.new()
    indicator.name = "ReviveIndicator"
    indicator.z_as_relative = false
    indicator.z_index = 11
    indicator.position = Vector2(-50, -145)
    indicator.size = Vector2(100, 55)
    indicator.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    indicator.add_theme_font_size_override("font_size", 16)
    indicator.add_theme_color_override("font_outline_color", Color.BLACK)
    indicator.add_theme_constant_override("outline_size", 3)
    indicator.visible = false
    player.body.add_child(indicator)
    indicator.add_to_group("qa_revive_indicators")

func _physics_process(delta: float) -> void:
    if not is_instance_valid(player) or not is_instance_valid(player.current): return
    if state == "alive" and (player.test_health <= 0.0 or player.mode in ["downing", "downed"]):
        _begin_downed()
    if state == "downed":
        # The existing Y QA shortcut exercises a successful revive.
        if player.mode == "reviving" or player.mode == "alive":
            player.test_health = player.max_health
            indicator.visible = false
            state = "alive"
            return
        remaining = maxf(0.0, remaining - delta)
        indicator.text = "Revive\n%ds\n▼" % ceili(remaining)
        if remaining <= 0.0:
            indicator.visible = false
            state = "fade"
            player.mode = "ghost_fade"
            player.transition = ""
            fade_elapsed = 0.0
    elif state == "fade":
        fade_elapsed = minf(FADE_SECONDS, fade_elapsed + delta)
        player.current.modulate.a = sprite_color.a * (1.0 - fade_elapsed / FADE_SECONDS)
        if fade_elapsed >= FADE_SECONDS:
            player.current.modulate = sprite_color
            player.mode = "ghost"
            player.transition = "ghost_float"
            player.current.play("ghost_float")
            state = "ghost"

func _begin_downed() -> void:
    if player.previewing:
        player.stop_preview()
    if player.has_method("cancel_skill"):
        player.cancel_skill()
    sprite_color = player.current.modulate
    player.test_health = 0.0
    if player.mode not in ["downing", "downed"] and not player.request_down():
        # Airborne lethal hits retain gravity instead of teleporting to ground.
        player.mode = "downing"
        player.transition = "down"
        player.body.velocity.x = 0.0
        player.current.play("down")
    remaining = DOWNED_SECONDS
    indicator.visible = true
    indicator.text = "Revive\n%ds\n▼" % ceili(remaining)
    state = "downed"
