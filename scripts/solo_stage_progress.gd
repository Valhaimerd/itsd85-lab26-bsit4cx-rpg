extends RefCounted

const PATH := "user://stage_progress.cfg"
const SCENARIOS := preload("res://scripts/stages/ancient_forest/stage1_scenarios.gd")
const CLEARED_TIER_KEY := "ancient_forest_highest_cleared_tier"

# Biome progress policy methods used by the map rail and the LAN host.
static func is_cleared(path := PATH) -> bool:
    return ancient_forest_cleared(path)

static func highest_unlocked_tier(path := PATH) -> int:
    return highest_unlocked_ancient_forest_tier(path)

static func allowed_tier(tier: int, path := PATH) -> int:
    return allowed_ancient_forest_tier(tier, path)

static func record_clear(path := PATH, tier := SCENARIOS.Tier.DIM) -> Error:
    return record_ancient_forest_clear(path, tier)

static func ancient_forest_cleared(path := PATH) -> bool:
    var progress := ConfigFile.new()
    return progress.load(path) == OK and progress.get_value("solo", "ancient_forest_cleared", false) == true

static func _highest_cleared(progress: ConfigFile) -> int:
    var value = progress.get_value("solo", CLEARED_TIER_KEY, -1)
    return value if value is int and value >= 0 and value < SCENARIOS.TIER_NAMES.size() else -1

static func highest_unlocked_ancient_forest_tier(path := PATH) -> int:
    var progress := ConfigFile.new()
    if progress.load(path) != OK:
        return SCENARIOS.Tier.DIM
    return mini(_highest_cleared(progress) + 1, SCENARIOS.Tier.PITCH_BLACK)

static func allowed_ancient_forest_tier(tier: int, path := PATH) -> int:
    tier = SCENARIOS.normalize_tier(tier)
    return tier if tier <= highest_unlocked_ancient_forest_tier(path) else SCENARIOS.Tier.DIM

static func record_ancient_forest_clear(path := PATH, tier := SCENARIOS.Tier.DIM) -> Error:
    var progress := ConfigFile.new()
    var status := progress.load(path)
    if status != OK and status != ERR_FILE_NOT_FOUND:
        return status
    var highest := _highest_cleared(progress)
    if tier != SCENARIOS.normalize_tier(tier) or tier > highest + 1:
        return ERR_INVALID_PARAMETER
    progress.set_value("solo", "ancient_forest_cleared", true)
    progress.set_value("solo", CLEARED_TIER_KEY, maxi(highest, tier))
    return progress.save(path)
