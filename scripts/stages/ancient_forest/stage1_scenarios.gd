extends RefCounted

enum Tier { DIM, DARK, PITCH_BLACK }

const TIER_NAMES := ["Dim", "Dark", "Pitch Black"]
# Species indices are fixed by forest_monster_catalog.gd.
# Strength rises from Treant, Wolf and Goblin to Golem, Troll and Moss Monster.
const RULES := [
    {
        "boss_health": 600, "boss_damage_percent": 0,
        "live_cap": 4, "boss_add_cap": 2,
        "cone_degrees": 140, "turn_delay": 0.1,
        "outside_darkening": 0.0, "preview_tint": Color(1.0, 1.0, 1.0),
        "waves": [
            [0, 2, 2],
            [0, 2, 9, 2],
            [9, 2, 0, 3, 2],
            [9, 2, 0, 3, 5, 2],
            [9, 0, 3, 2, 5, 9, 3],
            [9, 0, 3, 5, 2, 5, 9, 3],
            [9, 5, 3, 5, 0, 9, 3, 9, 5],
            [9, 3, 5, 9, 3, 5, 9, 3, 9, 5],
        ],
    },
    {
        "boss_health": 800, "boss_damage_percent": 20,
        "live_cap": 5, "boss_add_cap": 3,
        "cone_degrees": 134, "turn_delay": 0.2,
        "outside_darkening": 0.4, "preview_tint": Color(0.80, 0.80, 0.82),
        "waves": [
            [0, 2, 9, 2, 3],
            [9, 2, 0, 3, 9],
            [9, 0, 3, 2, 5, 9],
            [3, 0, 9, 5, 2, 3],
            [9, 5, 3, 0, 1, 9, 3],
            [3, 5, 9, 1, 0, 3, 3],
            [9, 1, 3, 5, 9, 4, 0, 3],
            [3, 1, 9, 5, 3, 4, 9, 3],
            [5, 1, 3, 9, 4, 5, 3, 1, 9],
            [3, 1, 5, 9, 4, 3, 1, 5, 5],
            [3, 1, 5, 4, 9, 4, 3, 1, 5, 5],
            [3, 1, 5, 4, 3, 1, 5, 1, 5, 1],
        ],
    },
    {
        "boss_health": 1000, "boss_damage_percent": 40,
        "live_cap": 6, "boss_add_cap": 3,
        "cone_degrees": 128, "turn_delay": 0.3,
        "outside_darkening": 0.9, "preview_tint": Color(0.60, 0.60, 0.64),
        "waves": [
            [9, 2, 3, 0, 5, 9],
            [3, 0, 9, 5, 0, 3],
            [9, 5, 3, 0, 1, 9],
            [3, 5, 9, 1, 0, 3, 3],
            [5, 3, 1, 9, 3, 4, 0],
            [3, 1, 5, 9, 4, 3, 9],
            [3, 1, 5, 9, 4, 3, 1, 3],
            [5, 1, 3, 6, 9, 4, 3, 3],
            [5, 1, 3, 4, 3, 5, 1, 5],
            [3, 1, 5, 7, 3, 4, 5, 1, 3],
            [5, 1, 3, 6, 5, 4, 3, 1, 1],
            [5, 1, 3, 8, 5, 4, 3, 1, 5],
            [5, 1, 3, 7, 5, 4, 3, 1, 1, 1],
            [5, 1, 3, 8, 5, 4, 3, 1, 1, 1],
            [5, 1, 4, 1, 5, 4, 1, 5, 4, 1],
        ],
    },
]

static func normalize_tier(tier: int) -> int:
    return tier if tier >= Tier.DIM and tier < RULES.size() else Tier.DIM

static func get_rules(tier: int) -> Dictionary:
    return RULES[normalize_tier(tier)].duplicate(true)

static func resolve_rules(tier: int, provider: Script) -> Dictionary:
    var rules: Dictionary = provider.get_rules(tier)
    if not rules.has("outside_darkening"):
        rules = rules.duplicate()
        rules["outside_darkening"] = RULES[normalize_tier(tier)].outside_darkening
    return rules

static func scale_boss_damage(base_damage: int, increase_percent: int) -> int:
    return roundi(base_damage * (100 + increase_percent) / 100.0)

static func species_in(waves: Array) -> Array[int]:
    var species: Array[int] = []
    for wave: Array in waves:
        for index: int in wave:
            if index not in species:
                species.append(index)
    return species
