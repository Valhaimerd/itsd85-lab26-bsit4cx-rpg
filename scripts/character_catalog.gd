extends RefCounted

const MANIFEST = preload("res://scripts/content_manifest.gd")
const FRAME_LOADER = preload("res://scripts/characters/shared/character_frame_loader.gd")
const BODY_MANIFEST := "res://docs/character-phase1-manifest.json"
const IDLE_LINEUP := "res://assets/characters/CharacterIdleLineup.tscn"

# These positions also identify class stats and protocol revision 1 selections.
# Append classes here. Change visible ordering in DISPLAY_ORDER independently.
const IDS := [&"warrior", &"rogue", &"archer", &"paladin", &"priest", &"fire_mage", &"frost_mage", &"arcane_mage"]
const DISPLAY_ORDER := IDS
const NAMES := ["Warrior", "Rogue", "Archer", "Paladin", "Priest", "Fire Mage", "Frost Mage", "Arcane Mage"]
const NODE_NAMES := ["Warrior", "Rogue", "Archer", "Paladin", "Priest", "FireMage", "FrostMage", "ArcaneMage"]

const LORE := [
    "He learned to wield a double axe among the cliffside forges of his draconian home.",
    "He learned to move unseen through the lantern-lit ruins of his goblin hideout.",
    "She learned to hunt with a bow among the treetop homes of her dark elf village.",
    "The veteran dwarf trained in a fortress courtyard and swore to guard its chapel.",
    "She learned to heal in a quiet elven sanctuary.",
    "She learned to shape flame at the hearth of her secluded forest cottage.",
    "She learned to shape ice along the cold shores of her merfolk homeland.",
    "He studied arcane magic in a secluded tower lined with books and crystal.",
]
const PORTRAIT_CROP_ORIGINS := [Vector2(18, 2), Vector2(20, 11), Vector2(17, 7), Vector2(16, 13), Vector2(17, 10.32), Vector2(18, 12), Vector2(18, 10), Vector2(16, 8)]

# Order matches the skill rows in character selection. Warrior's manifest uses short keys.
const SKILL_NAMES := [
    ["Throw Weapon", "Wild Charge", "Berserker", "Killing Spree", "Whirlwind"],
    ["Shock Powder", "Shadowstep", "Mutilate", "Coated Blades", "Swipe"],
    ["Power Shot", "Barrage", "Rain of Arrows", "Rhythm", "Kick"],
    ["Purge Heal", "Divine Oath", "Battle Banner", "Vanguard", "Guard"],
    ["Penance", "Circle of Healing", "Barrier", "Healing Focus", "Radiant Burst"],
    ["Fire Breath", "Meteor", "Wall of Flames", "Scorching Flames", "Fireball"],
    ["Frost Nova", "Ice Lance", "Blizzard", "Winter's Chill", "Icicle"],
    ["Arcane Missiles", "Arcane Beam", "Burst Blink", "Fissile Magic", "Arcane Blast"],
]
const ACTOR_PATHS := [
    "res://scripts/characters/warrior/warrior_skill_qa.gd",
    "res://scripts/characters/rogue/rogue_skill_qa.gd",
    "res://scripts/characters/archer/archer_skill_qa.gd",
    "res://scripts/characters/paladin/paladin_skill_qa.gd",
    "res://scripts/characters/priest/priest_skill_qa.gd",
    "res://scripts/characters/fire_mage/fire_mage_skill_qa.gd",
    "res://scripts/characters/frost_mage/frost_mage_skill_qa.gd",
    "res://scripts/characters/arcane_mage/arcane_mage_skill_qa.gd",
]
const HUD_PATHS := [
    "res://scripts/ui/hud/warrior_skill_hud.gd",
    "res://scripts/ui/hud/rogue_skill_hud.gd",
    "res://scripts/ui/hud/archer_skill_hud.gd",
    "res://scripts/ui/hud/paladin_skill_hud.gd",
    "res://scripts/ui/hud/priest_skill_hud.gd",
    "res://scripts/ui/hud/fire_mage_skill_hud.gd",
    "res://scripts/ui/hud/frost_mage_skill_hud.gd",
    "res://scripts/ui/hud/arcane_mage_skill_hud.gd",
]
const WARRIOR_ICON_KEYS := ["throw", "wild", "berserk", "passive", "whirlwind"]

static func has_index(index: int) -> bool:
    return index >= 0 and index < IDS.size()

static func actor_path(index: int) -> String:
    return ACTOR_PATHS[index]

static func hud_path(index: int) -> String:
    return HUD_PATHS[index]

static func skill_manifest_path(id: StringName) -> String:
    return "res://docs/%s-phase2-manifest.json" % String(id).replace("_", "-")

static func skill_manifest(id: StringName) -> Variant:
    return MANIFEST.read(skill_manifest_path(id))

static func icon_path(index: int, row: int, icons: Dictionary) -> String:
    var key: String = WARRIOR_ICON_KEYS[row] if IDS[index] == &"warrior" else SKILL_NAMES[index][row]
    return icons.get(key, {}).get("path", "")

static func idle_preview(index: int, body: Dictionary) -> SpriteFrames:
    var actions: Dictionary = body.get("classes", {}).get(NODE_NAMES[index], {}).get("actions", {})
    if not actions.has("idle"):
        push_error("%s has no registered idle preview." % IDS[index])
        return null
    return FRAME_LOADER.build_library({"idle": actions.idle})

static func default_portrait(index: int, body: Dictionary, idle: SpriteFrames = null) -> Texture2D:
    var class_art: Dictionary = body.get("classes", {}).get(NODE_NAMES[index], {})
    var spec: Dictionary = class_art.get("default_portrait", {})
    var path: String = spec.get("path", "")
    var crop := AtlasTexture.new()
    if not path.is_empty() and ResourceLoader.exists(path, "Texture2D"):
        var portrait := load(path) as Texture2D
        if portrait != null:
            var bounds: Array = spec.get("crop", [])
            if bounds.size() == 4:
                var region := Rect2(bounds[0], bounds[1], bounds[2], bounds[3])
                if region.has_area() and region.size.x == region.size.y and Rect2(Vector2.ZERO, portrait.get_size()).encloses(region):
                    crop.atlas = portrait
                    crop.region = region
                    crop.filter_clip = true
                    return crop
            return portrait
    if idle == null:
        idle = idle_preview(index, body)
    if idle == null:
        return null
    var frame := idle.get_frame_texture(&"idle", 0) as AtlasTexture
    crop.atlas = frame.atlas
    crop.region = Rect2(frame.region.position + PORTRAIT_CROP_ORIGINS[index], Vector2(32, 32))
    return crop
