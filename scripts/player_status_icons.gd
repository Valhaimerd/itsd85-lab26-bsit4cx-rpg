extends RefCounted
## Display state for the recipient of active player buffs and monster debuffs.

const SKILL_ICONS := "res://assets/ui/phase2/"
const STATUS_ICONS := "res://assets/ui/status/"
const DEFINITIONS := {
    "divine_oath": ["Divine Oath", "Increases direct damage by 10% and reduces incoming damage by 20%.", "Paladin/Divine Oath.png"],
    "battle_banner": ["Battle Banner", "Grants 20% movement speed, 25% action speed, and 4 HP every 2 seconds while inside the banner.", "Paladin/Battle Banner.png"],
    "penance_absorption": ["Penance absorption", "Absorbs incoming damage.", "Priest/Penance.png"],
    "barrier": ["Barrier", "Protected within the barrier.", "Priest/Barrier.png"],
    "healing_focus": ["Healing Focus", "Your casts grant stacks that strengthen the healing and shields you give.", "Priest/Healing Focus.png"],
    "root": ["Root", "Cannot move horizontally.", "Root.png", "ROOT"],
    "stun": ["Stun", "Actions are interrupted and briefly disabled.", "Stun.png", "STUN"],
    "poison": ["Poison", "Takes damage over time from active poison stacks.", "Poison.png", "PSN"],
    "web_slow": ["Web Slow", "Movement is slowed by a spider web.", "Web Slow.png", "WEB"],
}

static func collect(actor: Node, party: Array) -> Dictionary:
    var effects := {}
    if actor.mode != "alive" or actor.test_health <= 0.0:
        return effects
    _add(effects, "divine_oath", actor.oath_remaining())
    if actor.selected == 4:
        _add(effects, "healing_focus", actor.healing_focus_left, actor.healing_focus_stacks)
    var recipient_key: int = actor.body.get_instance_id()
    var feet: Vector2 = actor.body.global_position
    for caster in party:
        if not is_instance_valid(caster):
            continue
        if caster.selected == 3 and caster.banner_remaining > 0.0 and is_instance_valid(caster.banner_fx) and caster._banner_area().has_point(feet):
            _add(effects, "battle_banner", caster.banner_remaining)
        if caster.selected != 4 or caster.mode not in ["alive", "reviving"] or caster.test_health <= 0.0:
            continue
        if caster.barrier_left > 0.0 and (feet + Vector2(0, -40)).distance_to(caster.barrier_center) <= caster.BARRIER_RADIUS:
            _add(effects, "barrier", caster.barrier_left)
        var state: Dictionary = caster.recipient_state.get(recipient_key, {})
        if not state.is_empty() and state.shield > 0.0:
            _add(effects, "penance_absorption", state.shield_left, state.stacks)
    var root := actor.get_node_or_null("MossRoot")
    var stun := actor.get_node_or_null("MonsterQAStun")
    var slow := actor.get_node_or_null("MonsterQASlow")
    var poison := actor.get_node_or_null("MonsterQAPoison")
    if root != null:
        _add(effects, "root", root.remaining)
    if stun != null:
        _add(effects, "stun", stun.remaining)
    if slow != null and slow.effects.has("spider_web"):
        _add(effects, "web_slow", slow.effects["spider_web"].left)
    if poison != null:
        var seconds := 0.0
        var stacks := 0
        for stack: Vector2 in poison.stacks:
            if stack.x > 0.0:
                seconds = maxf(seconds, stack.x)
                stacks += 1
        _add(effects, "poison", seconds, stacks)
    return effects

static func _add(effects: Dictionary, id: String, seconds: float, stacks := 0) -> void:
    if seconds <= 0.0:
        return
    var current: Array = effects.get(id, [0.0, 0])
    effects[id] = [maxf(current[0], seconds), maxi(current[1], stacks)]

static func describe(effects: Dictionary) -> Array:
    var rows: Array = []
    for id in DEFINITIONS:
        if not effects.has(id):
            continue
        var definition: Array = DEFINITIONS[id]
        var path: String = (SKILL_ICONS if definition.size() == 3 else STATUS_ICONS) + definition[2]
        rows.append({"id": id, "name": definition[0], "description": definition[1],
            "icon": path if ResourceLoader.exists(path, "Texture2D") else "",
            "symbol": definition[3] if definition.size() == 4 else "",
            "seconds": effects[id][0], "stacks": effects[id][1]})
    return rows
