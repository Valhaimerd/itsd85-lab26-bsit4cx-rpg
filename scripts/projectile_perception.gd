extends Node

const RULES = preload("res://scripts/terrain_perception.gd")
const HIDDEN_OPACITY := 0.01
const FLIGHT := ["throw_flight", "dagger_flight", "sack_flight", "arrow_flight",
    "power_flight", "bundle_flight", "rain_arrow", "fireball_flight", "meteor_flight",
    "icicle_flight", "lance_flight", "penance_bolt_flight", "missiles_missile_flight"]
const CONTACT := ["throw_embed", "dagger_embed", "dagger_impact", "arrow_embed",
    "rain_embed", "fireball_impact", "meteor_impact", "meteor_explosion", "powder_burst",
    "icicle_impact", "lance_impact", "penance_impact", "missiles_missile_impact"]
var host: Node2D
var visuals: Dictionary = {}

static func register_action(visual: CanvasItem, source_node: Node, action: String) -> void:
    if action in FLIGHT or action.begins_with("blizzard_shard_"):
        register_visual(visual, source_node)
    elif action in CONTACT or action.begins_with("blizzard_impact_"):
        register_visual(visual, source_node, true)

static func register_visual(visual: CanvasItem, source_node: Node, contact := false) -> void:
    var cursor := source_node
    while is_instance_valid(cursor):
        var observer := cursor.get_node_or_null("ProjectilePerception")
        if not is_instance_valid(observer) and cursor.has_meta("projectile_perception_observer"):
            observer = cursor.get_meta("projectile_perception_observer").get_ref()
        if is_instance_valid(observer):
            observer._register(visual, contact)
            return
        cursor = cursor.get_parent()

static func unfaded_self_modulate(visual: CanvasItem) -> Color:
    var color := visual.self_modulate
    if visual.has_meta("projectile_visibility_observer"):
        var observer = visual.get_meta("projectile_visibility_observer").get_ref()
        if is_instance_valid(observer):
            var entry: Dictionary = observer.visuals.get(visual.get_instance_id(), {})
            color.a = entry.get("base_alpha", color.a)
    return color

func _ready() -> void:
    process_physics_priority = 100

func _register(visual: CanvasItem, contact: bool) -> void:
    if visual.has_meta("projectile_visibility_observer"): return
    visual.set_meta("projectile_visibility_observer", weakref(self))
    visual.set_meta("projectile_visibility_contact", contact)
    var key := visual.get_instance_id()
    # The perception multiplier uses self-modulate, leaving authored and LAN modulate intact.
    visuals[key] = {"source": weakref(visual), "layer": visual.visibility_layer,
        "contact": contact, "base_alpha": visual.self_modulate.a, "opacity": -1.0}
    visual.self_modulate.a = 0.0
    visual.visibility_layer = 0

func adopt_visuals(entries: Array) -> void:
    for entry: Dictionary in entries:
        var visual = entry.source.get_ref()
        if is_instance_valid(visual):
            visual.set_meta("projectile_visibility_observer", weakref(self))
            visuals[visual.get_instance_id()] = entry

func opacity_for(visual: CanvasItem) -> float:
    var entry: Dictionary = visuals.get(visual.get_instance_id(), {})
    return maxf(0.0, entry.get("opacity", 0.0))

func _physics_process(delta: float) -> void:
    var cinematic := is_instance_valid(host) and host.has_meta("stage_cinematic_subject")
    for key in visuals.keys():
        var entry: Dictionary = visuals[key]
        var visual = entry.source.get_ref()
        if not is_instance_valid(visual):
            visuals.erase(key)
            continue
        if not visual.is_inside_tree(): continue
        var perceived := sees(visual.global_position, entry.contact)
        var opacity := float(entry.opacity)
        if opacity < 0.0 or cinematic:
            opacity = float(perceived)
        else:
            opacity = RULES.fade_opacity(opacity, perceived, delta)
        if not perceived and opacity <= HIDDEN_OPACITY:
            opacity = 0.0
        entry.opacity = opacity
        visual.self_modulate.a = entry.base_alpha * opacity
        visual.visibility_layer = entry.layer if opacity > 0.0 else 0

func sees(position: Vector2, contact := false) -> bool:
    if not is_instance_valid(host) or host.has_meta("stage_cinematic_subject"): return false
    var body = host.get_meta("projectile_perception_body").get_ref() if host.has_meta("projectile_perception_body") else null
    if not is_instance_valid(body): return false
    return RULES.sees(host, body.global_position + Vector2(0, -40), position, contact)
