extends "res://scripts/ui/hud/warrior_skill_hud.gd"

var skill_origins: Dictionary = {}
var skill_positions: Dictionary = {}
var skill_wheel_radii: Dictionary = {}

func _ready() -> void:
    super._ready()
    var names := ["Guard", "Purge Heal", "Divine Oath", "Battle Banner"]
    for i in range(names.size()):
        slots[i].icon.texture = load(ICON_PATH + "Paladin/" + names[i] + ".png")

func begin_pointer(id: int, point: Vector2) -> void:
    super.begin_pointer(id, point)
    if owners.has(id) and String(owners[id]).begins_with("skill"):
        skill_origins[id] = point
        skill_positions[id] = point
        skill_wheel_radii[id] = _wheel_radius(point)
        var slot := int(String(owners[id]).trim_prefix("skill"))
        if slot in [1, 2] and skill_wheel_radii[id] < 24.0:
            push_warning("Targeting wheel has too little safe-area travel; review the skill button placement.")
        qa.set_skill_aim(slot, Vector2.ZERO, _world_point(point, slot, id))

func move_pointer(id: int, point: Vector2) -> void:
    if owners.has(id) and String(owners[id]).begins_with("skill") and skill_origins.has(id):
        skill_positions[id] = point
        var slot := int(String(owners[id]).trim_prefix("skill"))
        _update_skill_pointer(id, point, slot)
    else:
        super.move_pointer(id, point)

func end_pointer(id: int, point: Vector2) -> void:
    if owners.has(id) and String(owners[id]).begins_with("skill") and skill_origins.has(id):
        var slot := int(String(owners[id]).trim_prefix("skill"))
        if not _cancel_hit_rect().has_point(point):
            _update_skill_pointer(id, point, slot)
        skill_origins.erase(id)
        skill_positions.erase(id)
        skill_wheel_radii.erase(id)
    super.end_pointer(id, point)

func _wheel_radius(point: Vector2) -> float:
    var view := get_viewport().get_visible_rect()
    var inverse := canvas.get_global_transform().affine_inverse()
    var bounds := Rect2(inverse * view.position, view.size / canvas.scale)
    if OS.has_feature("mobile"):
        var safe := DisplayServer.get_display_safe_area()
        var window_size := Vector2(DisplayServer.window_get_size())
        if safe.size.x > 0 and safe.size.y > 0 and window_size.x > 0 and window_size.y > 0:
            var offset := Vector2(safe.position - DisplayServer.window_get_position())
            var ratio := view.size / window_size
            var safe_canvas := Rect2(inverse * (view.position + offset * ratio), Vector2(safe.size) * ratio / canvas.scale)
            bounds = bounds.intersection(safe_canvas)
    var radius := minf(100.0, minf(minf(point.x - bounds.position.x, bounds.end.x - point.x), minf(point.y - bounds.position.y, bounds.end.y - point.y)))
    return maxf(radius, 0.0)

func _update_skill_pointer(id: int, point: Vector2, slot: int) -> void:
    var displacement: Vector2 = point - skill_origins[id]
    if slot in [1, 2]:
        var dead_zone: float = minf(12.0, float(skill_wheel_radii[id]) * 0.2)
        displacement = Vector2.ZERO if displacement.length() <= dead_zone else displacement.normalized() * maxf(displacement.length(), 13.0)
    qa.set_skill_aim(slot, displacement, _world_point(point, slot, id))

func _world_point(point: Vector2, slot: int, id: int) -> Vector2:
    if slot in [1, 2]:
        var displacement: Vector2 = point - skill_origins[id]
        var radius: float = skill_wheel_radii.get(id, 0.0)
        var dead_zone := minf(12.0, radius * 0.2)
        var fraction := 0.0 if radius <= dead_zone else clampf((displacement.length() - dead_zone) / (radius - dead_zone), 0.0, 1.0)
        return qa.body.global_position + Vector2(0, -40) + displacement.normalized() * fraction * qa.target_range_for_skill(slot)
    var viewport_point: Vector2 = canvas.get_global_transform() * point
    return get_viewport().get_canvas_transform().affine_inverse() * viewport_point

func _process(delta: float) -> void:
    super._process(delta)
    for id in skill_positions:
        if owners.has(id) and skill_origins.has(id):
            var point: Vector2 = skill_positions[id]
            var slot := int(String(owners[id]).trim_prefix("skill"))
            _update_skill_pointer(id, point, slot)
