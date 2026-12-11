extends AnimatedSprite2D
var remaining := 0.1

static func flash(sprite: AnimatedSprite2D) -> void:
    if not is_instance_valid(sprite) or sprite.sprite_frames == null: return
    var overlay = sprite.get_node_or_null("DamageFlash")
    if not overlay:
        overlay = load("res://scripts/damage_flash.gd").new()
        overlay.name = "DamageFlash"
        if sprite.has_meta("lan_replica"):
            overlay.process_mode = Node.PROCESS_MODE_ALWAYS
        sprite.add_child(overlay)
    overlay.sprite_frames = sprite.sprite_frames
    overlay.animation = sprite.animation
    overlay.frame = sprite.frame
    overlay.offset = sprite.offset
    overlay.flip_h = sprite.flip_h
    overlay.flip_v = sprite.flip_v
    overlay.remaining = 0.1
    overlay.modulate = Color(1.0, 0.18, 0.18, 0.24)
    overlay.visible = true
    overlay.set_process(true)

func _process(delta: float) -> void:
    var sprite := get_parent() as AnimatedSprite2D
    if not sprite or not sprite.sprite_frames: queue_free(); return
    sprite_frames = sprite.sprite_frames
    animation = sprite.animation
    frame = sprite.frame
    offset = sprite.offset
    flip_h = sprite.flip_h
    flip_v = sprite.flip_v
    remaining -= delta
    if remaining <= 0.0: queue_free()
