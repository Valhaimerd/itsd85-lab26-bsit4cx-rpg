extends "res://scripts/characters/fire_mage/fire_mage_skill_qa.gd"

var arena_controlled := true
var arena_input_armed := true

func _audio_class() -> String:
    return "fire-mage"

func _input(event: InputEvent) -> void:
    if not arena_controlled or not arena_input_armed:
        return
    if event is InputEventKey and event.physical_keycode in [KEY_1, KEY_2, KEY_R, KEY_H, KEY_I]:
        return
    super._input(event)

func _physics_process(delta: float) -> void:
    if arena_controlled and not arena_input_armed:
        arena_input_armed = not (Input.is_action_pressed("qa_left") or Input.is_action_pressed("qa_right") or Input.is_action_pressed("qa_jump") or Input.is_action_pressed("qa_attack") or Input.is_action_pressed("qa_dash") or Input.is_action_pressed("qa_crouch") or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or Input.is_key_pressed(KEY_Z) or Input.is_key_pressed(KEY_X) or Input.is_key_pressed(KEY_C) or Input.is_key_pressed(KEY_V))
    if arena_controlled and arena_input_armed:
        super._physics_process(delta)
        return
    _advance_wall_window(delta)
    _advance_meteors(delta)
    _advance_fire_status(delta)
    _advance_skill_cooldowns(delta)
    body.velocity.x = 0.0
    if not body.is_on_floor():
        body.velocity.y += GRAVITY * delta
    body.move_and_slide()
    var knockback = get_node_or_null("TrollKnockback")
    if knockback: knockback.advance(delta)

func set_arena_controlled(value: bool) -> void:
    if arena_controlled and not value:
        cancel_skill()
        body.velocity.x = 0.0
        transition = ""
        current.play("idle")
    if arena_controlled != value: arena_input_armed = false
    arena_controlled = value

func _update_camera_and_pointer(_delta: float) -> void:
    pass
