extends RefCounted

static var light_texture: GradientTexture2D

const LIGHT_RADIUS_FACTOR := 1.3
const LIGHT_LAYERS := preload("res://scripts/world_light_layers.gd")
const DEFAULT_SKILL_RADIUS := 36.0 * 2.0
const PALADIN_MACE_FORMATIONS := ["purge_glow", "oath_pulse"]
const PALADIN_MACE_LIGHT_RADIUS := 12.0
# Flight's widest visible native frame is 107 pixels; its sprite is scaled 2x.
const METEOR_FLIGHT_RADIUS := 107.0

static func impact_radius(action: String, class_id: String, qa: Node2D) -> float:
    match class_id:
        "rogue":
            if action == "powder_burst": return qa.POWDER_STUN_RADIUS
        "paladin":
            if action == "oath_impact": return 120.0
        "priest":
            if action == "penance_impact": return qa.BOLT_RADIUS
            if action == "circle_healing_pulse": return qa.CIRCLE_RADIUS
        "fire-mage":
            if action == "meteor_explosion": return qa.METEOR_RADIUS
            if action == "fireball_impact": return qa.FIREBALL_RADIUS
        "frost-mage":
            if action == "nova_burst_and_fade": return qa.NOVA_RADIUS
        "arcane-mage":
            if action in ["blink_departure", "blink_arrival"]: return qa.BLINK_RADIUS
            if action == "fissile_secondary_explosion": return qa.FISSILE_RADIUS
    return 0.0

static func attach(effect: Node2D, action: String, class_id: String, qa: Node2D) -> void:
    # The simultaneous explosion already lights the same Meteor contact.
    if class_id == "fire-mage" and action in ["meteor_impact", "burn_particle"]:
        return
    var color := Color.TRANSPARENT
    match class_id:
        "warrior":
            if action.begins_with("berserk_"): color = Color("ff5252")
            elif action.begins_with("wind_"): color = Color("ffb276")
        "rogue":
            if action == "powder_burst": color = Color.WHITE
            elif action in ["shadow_departure", "shadow_arrival", "mutilate_x", "poison"]: color = Color("b77cf0")
        "archer":
            if action in ["power_mark", "power_flight"]: color = Color("ed9a4c")
        "paladin":
            if action in PALADIN_MACE_FORMATIONS: color = Color("e5ecff")
            elif action.begins_with("purge_") or action.begins_with("oath_") or action.begins_with("banner_"): color = Color("ffd983")
        "priest":
            if action.begins_with("radiant_") or action.begins_with("penance_") or action.begins_with("circle_") or action.begins_with("barrier_"): color = Color("ffe2a0")
        "fire-mage":
            if (action.begins_with("fireball_") or action.begins_with("meteor_") or action.begins_with("wall_") or action in ["breath_formation", "breath_hold", "breath_cone", "burn_status"]) and action != "wall_wall_disappear": color = Color("ff7925")
        "frost-mage":
            if action.begins_with("icicle_") or action.begins_with("nova_") or action.begins_with("lance_") or action.begins_with("blizzard_cloud_") or action.begins_with("blizzard_impact_") or action.begins_with("frozen_"): color = Color("8fdcff")
        "arcane-mage":
            if action.begins_with("blast_") or action.begins_with("missiles_") or action.begins_with("beam_") or action.begins_with("blink_") or action.begins_with("fissile_"): color = Color("c084ff")
    if color.a == 0:
        return
    var match_node: Node = qa.lan_match if "lan_match" in qa else null
    if is_instance_valid(match_node):
        effect.set_meta("terrain_skill_action", action)
        effect.set_meta("terrain_skill_class", class_id)
        qa._tag_lan_effect(effect)
    effect.ready.connect(func():
        _install.call_deferred(weakref(effect), action, class_id, weakref(qa), color)
    , CONNECT_ONE_SHOT)

static func _install(source: WeakRef, action: String, class_id: String, caster: WeakRef, color: Color) -> void:
    var effect := source.get_ref() as Node2D
    var qa := caster.get_ref() as Node2D
    if not is_instance_valid(effect) or not effect.is_inside_tree() or effect.is_queued_for_deletion() or not is_instance_valid(qa):
        return
    var match_node: Node = qa.lan_match if "lan_match" in qa else null
    if is_instance_valid(match_node) and match_node.finished:
        return
    var flash := class_id == "rogue" and action == "powder_burst"
    var mace_formation := class_id == "paladin" and action in PALADIN_MACE_FORMATIONS
    var banner_particle := class_id == "paladin" and action.begins_with("banner_particle_")
    var barrier := class_id == "priest" and action == "barrier_field"
    var meteor_flight := class_id == "fire-mage" and action == "meteor_flight"
    var burn_status := class_id == "fire-mage" and action == "burn_status"
    var beam_impact := class_id == "arcane-mage" and action == "beam_impact"
    var shard_impact := class_id == "frost-mage" and action.begins_with("blizzard_impact_")
    var area_sample := action in ["breath_cone", "beam_path"]
    var radius := impact_radius(action, class_id, qa)
    var group := "burning_status_lights" if burn_status else ("meteor_flight_lights" if meteor_flight else ("banner_particle_lights" if banner_particle else ("priest_barrier_lights" if barrier else ("beam_impact_lights" if beam_impact else ("shard_impact_lights" if shard_impact else ("terrain_area_lights" if area_sample else ("terrain_impact_lights" if radius > 0.0 else "terrain_skill_lights")))))))
    if not burn_status and effect.get_tree().get_nodes_in_group(group).size() >= (12 if banner_particle else (2 if barrier else (3 if shard_impact else (8 if beam_impact or area_sample or radius > 0.0 else 7)))):
        return
    if light_texture == null:
        var gradient := Gradient.new()
        gradient.set_color(0, Color.WHITE)
        gradient.set_color(1, Color.TRANSPARENT)
        light_texture = GradientTexture2D.new()
        light_texture.width = 128
        light_texture.height = 128
        light_texture.fill = GradientTexture2D.FILL_RADIAL
        light_texture.fill_from = Vector2(0.5, 0.5)
        light_texture.fill_to = Vector2(1.0, 0.5)
        light_texture.gradient = gradient
    var light := preload("res://scripts/terrain_effect_light.gd").new()
    light.qa = qa
    if is_instance_valid(match_node):
        light.qa = match_node.player
        var observer: Node = match_node.stage.get_node_or_null("ProjectilePerception")
        if is_instance_valid(observer):
            light.world_observer = weakref(observer)
    light.source = weakref(effect)
    if class_id == "warrior" and action == "berserk_aura":
        light.pulse_depth = 0.28
    elif burn_status:
        light.pulse_depth = 0.08
    if mace_formation:
        light.base_energy = 0.35
    elif class_id == "paladin" and (action.begins_with("oath_") or action.begins_with("purge_")):
        light.base_energy = 0.65
    if class_id == "priest" and action == "barrier_field":
        light.base_energy = 0.9
    var multiplier := 2.3 if class_id == "priest" else (2.5 if class_id == "fire-mage" else 1.5)
    light.base_energy *= multiplier
    if class_id == "arcane-mage":
        light.base_energy *= 1.25
    if class_id == "fire-mage" and action == "meteor_explosion":
        light.base_energy *= 1.875
    elif class_id == "fire-mage" and action == "breath_cone":
        light.base_energy *= 1.5
    if barrier:
        radius = qa.BARRIER_RADIUS
    elif meteor_flight:
        radius = METEOR_FLIGHT_RADIUS
    var light_radius := (radius if radius > 0.0 else DEFAULT_SKILL_RADIUS) * LIGHT_RADIUS_FACTOR
    light.texture_scale = (PALADIN_MACE_LIGHT_RADIUS if mace_formation else light_radius) / 64.0
    if flash:
        light.flash_duration = 0.25
        light.flash_peak = 1.5
    light.texture = light_texture
    light.color = color
    light.range_item_cull_mask = LIGHT_LAYERS.ALL
    # Fire and Wild Charge illuminate the scene. Personal status lights retain their full reach.
    if class_id == "fire-mage" and not burn_status:
        light.range_item_cull_mask &= ~LIGHT_LAYERS.FIRE_MAGE_BODY
    elif class_id == "warrior" and action.begins_with("wind_"):
        light.range_item_cull_mask &= ~LIGHT_LAYERS.WARRIOR_BODY
    light.energy = 0.0
    light.shadow_enabled = true
    light.add_to_group(group)
    var parent: Node = match_node if is_instance_valid(match_node) else qa
    parent.add_child(light)
