extends "res://scripts/ui/hud/rogue_skill_hud.gd"

const BOW_AIM_DEAD_ZONE := 18.0
const BOW_AIM_TIME_CONSTANT := 0.045

var ammo_label: Label
var bow_pointer_active := false
var bow_pointer_aim := Vector2.RIGHT
var bow_pointer_target := Vector2.RIGHT

func _ready() -> void:
    super._ready()
    var names := ["Kick", "Power Shot", "Barrage", "Rain of Arrows"]
    for i in range(names.size()):
        slots[i].icon.texture = load(ICON_PATH + "Archer/" + names[i] + ".png")
    ammo_label = _label(right_controls, "", slots[0].frame.position + Vector2(9, SKILL_SIZE.y - 24), Vector2(SKILL_SIZE.x - 18, 22), 16)

func _process(delta: float) -> void:
    super._process(delta)
    if qa.is_node_ready():
        _advance_bow_aim(delta)

func refresh_presentation() -> void:
    super.refresh_presentation()
    if not qa.is_node_ready():
        return
    var aiming: bool = qa.transition in ["bow_draw", "bow_hold"]
    var icon_name := "Bow Arrow" if aiming else "Kick"
    slots[0].icon.texture = load(ICON_PATH + "Archer/" + icon_name + ".png")
    var recharge_remaining: float = maxf(0.0, qa.AMMO_RECHARGE_SECONDS - qa.ammo_recharge_elapsed)
    slots[0].timer.text = "%ds" % ceili(recharge_remaining) if qa.arrows < qa.MAX_ARROWS else ""
    ammo_label.text = str(qa.arrows)

func begin_pointer(id: int, point: Vector2) -> void:
    var existing := owners.has(id)
    super.begin_pointer(id, point)
    if not existing and owners.get(id) == "attack":
        bow_pointer_active = true
        bow_pointer_aim = Vector2(qa.facing, 0)
        bow_pointer_target = bow_pointer_aim
        qa.bow_release_aim = Vector2.ZERO
        qa.bow_preview_aim = Vector2.ZERO
        qa.set_attack_aim(bow_pointer_aim)
        move_pointer(id, point)

func _update_attack_pointer(drag: Vector2, _radius: float) -> void:
    if bow_pointer_active and drag.length() >= BOW_AIM_DEAD_ZONE:
        bow_pointer_target = drag.normalized()

func _advance_bow_aim(delta: float) -> void:
    if not bow_pointer_active:
        return
    var weight := 1.0 - exp(-delta / BOW_AIM_TIME_CONSTANT)
    bow_pointer_aim = Vector2.from_angle(lerp_angle(bow_pointer_aim.angle(), bow_pointer_target.angle(), weight))
    qa.set_attack_aim(bow_pointer_aim)

func end_pointer(id: int, point: Vector2) -> void:
    if owners.get(id) == "attack" and bow_pointer_active:
        qa.bow_release_aim = qa.bow_preview_aim if qa.bow_preview_aim != Vector2.ZERO else qa._bow_guide_aim()
        bow_pointer_active = false
    super.end_pointer(id, point)

func _cancel_skill_input(slot: int = -1) -> void:
    if slot < 0:
        bow_pointer_active = false
        qa.bow_release_aim = Vector2.ZERO
        qa.set_attack_aim(Vector2.ZERO)
    super._cancel_skill_input(slot)
