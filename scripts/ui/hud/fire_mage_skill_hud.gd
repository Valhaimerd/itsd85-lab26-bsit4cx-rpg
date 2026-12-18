extends "res://scripts/ui/hud/rogue_skill_hud.gd"

var wall_count: Label
var window_track: ColorRect
var window_fill: ColorRect

func _ready() -> void:
    super._ready()
    var names := ["Fireball", "Fire Breath", "Meteor", "Wall of Flames"]
    for i in range(names.size()):
        slots[i].icon.texture = load(ICON_PATH + "Fire Mage/" + names[i] + ".png")
    var pos: Vector2 = slots[3].frame.position
    window_track = ColorRect.new()
    window_track.position = pos + Vector2(7, SKILL_SIZE.y - 13)
    window_track.size = Vector2(SKILL_SIZE.x - 14, 6)
    window_track.color = Color("322223")
    window_track.mouse_filter = Control.MOUSE_FILTER_IGNORE
    right_controls.add_child(window_track)
    window_fill = ColorRect.new()
    window_fill.color = Color("ffa944")
    window_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
    window_track.add_child(window_fill)
    wall_count = _label(right_controls, "", pos + Vector2(SKILL_SIZE.x - 30, 2), Vector2(25, 24), 18)

func refresh_presentation() -> void:
    super.refresh_presentation()
    if not qa.is_node_ready():
        return
    window_track.visible = qa.wall_window > 0.0
    wall_count.visible = qa.wall_window > 0.0
    if window_track.visible:
        window_fill.size = Vector2(window_track.size.x * clampf(1.0 - qa.wall_window / 6.0, 0.0, 1.0), 6)
        wall_count.text = str(qa.wall_remaining)
        slots[3].timer.text = "%ds" % ceili(qa.wall_window)
