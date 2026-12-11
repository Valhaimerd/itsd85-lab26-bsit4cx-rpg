extends Node

const RULES = preload("res://scripts/terrain_perception.gd")
const FLIGHT := ["throw_flight", "dagger_flight", "sack_flight", "arrow_flight",
    "power_flight", "bundle_flight", "rain_arrow", "fireball_flight", "meteor_flight",
    "icicle_flight", "lance_flight", "penance_bolt_flight", "missiles_missile_flight"]
const CONTACT := ["throw_embed", "dagger_embed", "dagger_impact", "arrow_embed",
    "rain_embed", "fireball_impact", "meteor_impact", "meteor_explosion", "powder_burst",
    "icicle_impact", "lance_impact", "penance_impact", "missiles_missile_impact"]
var host: Node2D
var visuals: Dictionary = {}

static func register_action(visual: CanvasItem, owner: Node, action: String) -> void:
    if action in FLIGHT or action.begins_with("blizzard_shard_"):
        register_visual(visual, owner)
    elif action in CONTACT or action.begins_with("blizzard_impact_"):
        register_visual(visual, owner, true)

static func register_visual(visual: CanvasItem, owner: Node, contact := false) -> void:
    var cursor := owner
    while is_instance_valid(cursor):
        var observer := cursor.get_node_or_null("ProjectilePerception")
        if not is_instance_valid(observer) and cursor.has_meta("projectile_perception_observer"):
            observer = cursor.get_meta("projectile_perception_observer").get_ref()
        if is_instance_valid(observer):
            observer._register(visual, contact)
            return
        cursor = cursor.get_parent()

func _ready() -> void:
    process_physics_priority = 100

func _register(visual: CanvasItem, contact: bool) -> void:
    if visual.has_meta("projectile_visibility_observer"): return
    visual.set_meta("projectile_visibility_observer", weakref(self))
    visual.set_meta("projectile_visibility_contact", contact)
    var key := visual.get_instance_id()
    visuals[key] = [weakref(visual), visual.visibility_layer, contact]
    visual.visibility_layer = 0

func _physics_process(_delta: float) -> void:
    for key in visuals.keys():
        var entry: Array = visuals[key]
        var visual = entry[0].get_ref()
        if not is_instance_valid(visual):
            visuals.erase(key)
            continue
        if not visual.is_inside_tree(): continue
        visual.visibility_layer = entry[1] if sees(visual.global_position, entry[2]) else 0

func sees(position: Vector2, contact := false) -> bool:
    if not is_instance_valid(host) or host.has_meta("stage_cinematic_subject"): return false
    var body = host.get_meta("projectile_perception_body").get_ref() if host.has_meta("projectile_perception_body") else null
    if not is_instance_valid(body): return false
    return RULES.sees(host, body.global_position + Vector2(0, -40), position, contact)
