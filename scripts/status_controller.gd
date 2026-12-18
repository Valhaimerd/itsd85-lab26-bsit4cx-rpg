extends Node

# Shared status state. Actors must explicitly consume these queries in their
# movement and combat controllers; this node never changes physics itself.
var immunities: Dictionary = {}
var root_policy := "refresh"
var root_immunity_duration := 0.0
var root_immunity_remaining := 0.0
var effects: Dictionary = {}
var visuals: Dictionary = {}
var visual_expiry_actions: Dictionary = {}

func apply_status(kind: String, duration: float, source: Node = null, strength: float = 0.0) -> bool:
    if kind not in ["root", "stun", "slow", "freeze", "poison"] or duration <= 0.0 or immunities.get(kind, false): return false
    if kind == "root" and (root_immunity_remaining > 0.0 or (root_policy == "ignore" and effects.has(kind))): return false
    effects[kind] = {"remaining": duration, "source": weakref(source) if is_instance_valid(source) else null, "strength": clampf(strength, 0.0, 1.0)}
    if kind == "root" and not is_instance_valid(visuals.get(kind)) and get_parent() is Node2D:
        visuals[kind] = preload("res://scripts/shared_root_visual.gd").attach(get_parent())
    if kind == "stun" and not is_instance_valid(visuals.get(kind)) and get_parent() is Node2D:
        var frames := SpriteFrames.new()
        frames.set_animation_speed("default", 10.0)
        var texture := load("res://assets/characters/paladin/skills/RENDERED_PALADIN_MACESHIELD_STUN_LOOP_WHITE_V1.png") as Texture2D
        for index in range(10):
            var atlas := AtlasTexture.new()
            atlas.atlas = texture
            atlas.region = Rect2(index * 64, 0, 64, 64)
            frames.add_frame("default", atlas)
        var halo := AnimatedSprite2D.new()
        halo.sprite_frames = frames
        halo.scale *= 1.4
        halo.position = Vector2(0, -90)
        get_parent().add_child(halo)
        halo.play()
        visuals[kind] = halo
    return true

func has_status(kind: String) -> bool:
    return effects.has(kind)

func set_status_visual(kind: String, visual: Node, on_expiry: Callable) -> void:
    visuals[kind] = visual
    visual_expiry_actions[kind] = on_expiry

func movement_multiplier() -> float:
    if has_status("root") or has_status("stun") or has_status("freeze"): return 0.0
    return 1.0 - float(effects["slow"].strength) if has_status("slow") else 1.0

func can_attack() -> bool:
    return not has_status("stun") and not has_status("freeze")

func clear_all() -> void:
    effects.clear()
    for visual in visuals.values():
        if is_instance_valid(visual): visual.queue_free()
    visuals.clear()
    visual_expiry_actions.clear()
    root_immunity_remaining = 0.0

func _physics_process(delta: float) -> void:
    if get_parent() and "alive" in get_parent() and not get_parent().alive:
        clear_all()
        return
    root_immunity_remaining = maxf(0.0, root_immunity_remaining - delta)
    for kind in effects.keys():
        effects[kind].remaining = maxf(0.0, effects[kind].remaining - delta)
        if effects[kind].remaining <= 0.0:
            effects.erase(kind)
            if is_instance_valid(visuals.get(kind)): visuals[kind].queue_free()
            visuals.erase(kind)
            var on_expiry: Callable = visual_expiry_actions.get(kind, Callable())
            visual_expiry_actions.erase(kind)
            if on_expiry.is_valid(): on_expiry.call()
            if kind == "root": root_immunity_remaining = root_immunity_duration
