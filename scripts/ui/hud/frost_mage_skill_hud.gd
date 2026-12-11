extends "res://scripts/ui/hud/rogue_skill_hud.gd"

func _ready() -> void:
    super._ready()
    var names := ["Icicle", "Frost Nova", "Ice Lance", "Blizzard"]
    for i in range(names.size()):
        slots[i].icon.texture = load(ICON_PATH + "Frost Mage/" + names[i] + ".png")
