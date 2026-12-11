extends "res://scripts/ui/hud/rogue_skill_hud.gd"

func _ready() -> void:
    super._ready()
    var names := ["Arcane Blast", "Arcane Missiles", "Arcane Beam", "Burst Blink"]
    for i in range(names.size()):
        slots[i].icon.texture = load(ICON_PATH + "Arcane Mage/" + names[i] + ".png")

func _world_point(point: Vector2, slot: int, id: int) -> Vector2:
    if slot in [0, 1]:
        var displacement: Vector2 = point - skill_origins[id]
        var radius: float = skill_wheel_radii.get(id, 0.0)
        var dead_zone := minf(12.0, radius * 0.2)
        var fraction := 0.0 if radius <= dead_zone else clampf((displacement.length() - dead_zone) / (radius - dead_zone), 0.0, 1.0)
        return qa.body.global_position + Vector2(0, -40) + displacement.normalized() * fraction * qa.target_range_for_skill(slot)
    return super._world_point(point, slot, id)

func _update_skill_pointer(id: int, point: Vector2, slot: int) -> void:
    if slot in [0, 1]:
        var displacement: Vector2 = point - skill_origins[id]
        var dead_zone: float = minf(12.0, float(skill_wheel_radii[id]) * 0.2)
        displacement = Vector2.ZERO if displacement.length() <= dead_zone else displacement.normalized() * maxf(displacement.length(), 13.0)
        qa.set_skill_aim(slot, displacement, _world_point(point, slot, id))
    else:
        super._update_skill_pointer(id, point, slot)
