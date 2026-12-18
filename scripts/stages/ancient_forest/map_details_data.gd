extends RefCounted

const SCENARIOS = preload("res://scripts/stages/ancient_forest/stage1_scenarios.gd")
const LESHEN_ACTOR = preload("res://scripts/monsters/bosses/leshen/leshen_controlled.gd")
const WISP_ACTOR = preload("res://scripts/monster_wisp_ai.gd")
const MONSTERS = preload("res://scripts/forest_monster_catalog.gd")
const FOREST_SCENARIO_LORE := [
    "Treants stir at dusk as wolves leave their trails. Goblins slip among the roots, and webs and spores gather along the path to Leshen's grove.",
    "Boars crash through the undergrowth as the canopy darkens. Wisps flicker through the branches, lighting the last stretch of trail to Leshen's grove.",
    "Golems rise where roots split the stone. Trolls drive trespassers off the trail, and moss monsters bind them with vines beneath Leshen's canopy.",
]
const FOREST_PROFILES := {
    0: {
        "attack": "Bite · 8", "cooldown": "3 s",
        "lore": "A lean forest hunter that rushes its prey with a short lunge and a bite.",
    },
    1: {
        "attack": "Tusk Charge · 10", "cooldown": "3 s",
        "lore": "A heavy, bristle-backed beast that lowers its tusks and charges straight ahead.",
    },
    2: {
        "attack": "Branch Sweep · 10", "cooldown": "3 s",
        "lore": "A living tree that guards its ground with a wide swing of its branches.",
    },
    3: {
        "attack": "Web Shot · 6", "cooldown": "6 s",
        "mechanics": "Slows by 35% for 2 s. Immune to poison.",
        "lore": "A venomous woodland ambusher that snares prey with a slowing web.",
    },
    4: {
        "attack": "Spark · 8", "cooldown": "5 s",
        "mechanics": "Projectile speed · %.1f units/s" % WISP_ACTOR.SPARK_SPEED,
        "lore": "A small forest spirit made of wavering light. It rises as prey approaches and fires an arcane spark.",
    },
    5: {
        "attack": "Spore Burst · 9", "cooldown": "8 s",
        "mechanics": "Poison deals 1 damage per second for 3 s per stack.",
        "lore": "A small woodland mushroom creature that releases poisonous spores when approached closely.",
    },
    6: {
        "attack": "Ground Slam · 22", "cooldown": "3 s",
        "mechanics": "Stuns for 1 s.",
        "lore": "A heavy stone creature that strikes the ground with its fist, stunning nearby prey.",
    },
    7: {
        "attack": "Club Sweep · 18", "cooldown": "1 s",
        "mechanics": "Knocks targets back.",
        "lore": "A hulking forest brute that lunges forward and swings a heavy club.",
    },
    8: {
        "attack": "Vine Whip · 14", "cooldown": "3 s",
        "mechanics": "Roots for 2 s.",
        "lore": "A slow guardian draped in moss that lashes out with a vine to pin prey in place.",
    },
    9: {
        "attack": "Stick Swing · 6", "cooldown": "1 s",
        "lore": "A small, quick forest dweller that closes the gap to strike with a stick.",
    },
}

static func leshen_profile(rules: Dictionary) -> Dictionary:
    var increase: int = rules.boss_damage_percent
    var claw := SCENARIOS.scale_boss_damage(LESHEN_ACTOR.CLAW_DAMAGE, increase)
    var thorn := SCENARIOS.scale_boss_damage(LESHEN_ACTOR.THORN_DAMAGE, increase)
    var roots := SCENARIOS.scale_boss_damage(LESHEN_ACTOR.ROOT_DAMAGE, increase)
    return {
        "name": "Leshen",
        "portrait": "res://assets/ui/hud/Leshen Boss Portrait Source.png",
        "hp": rules.boss_health, "speed": LESHEN_ACTOR.SPEED,
        "attack": "Claw · %d\nThorn Throw · %d\nRoot Eruption · %d" % [claw, thorn, roots],
        "cooldown": "Claw · 3 s\nThorn Throw · 5 s\nRoot Eruption · 12 s\nCharge · 14 s",
        "lore": "An ancient guardian of the forest. It wields its claws, thorn-covered branches and the roots beneath its feet.",
    }

static func forest_roster(waves: Array) -> Array[Dictionary]:
    var lineup: Array = MONSTERS.lineup()
    var roster: Array[Dictionary] = []
    for species in SCENARIOS.species_in(waves):
        if not FOREST_PROFILES.has(species):
            continue
        var entry: Dictionary = lineup[MONSTERS.regular_slot(species)]
        var profile: Dictionary = FOREST_PROFILES[species].duplicate()
        var vitals: Vector2i = MONSTERS.VITALS[entry.id]
        profile.hp = vitals.x
        profile.speed = vitals.y
        profile.name = entry.name
        profile.portrait = entry.clips.idle.path
        profile.frame = Rect2i(0, 0, 128, 128)
        roster.append(profile)
    return roster

static func scenario_details(tier: int) -> Dictionary:
    tier = SCENARIOS.normalize_tier(tier)
    var rules := SCENARIOS.get_rules(tier)
    var waves: Array = rules.waves
    var species := SCENARIOS.species_in(waves)
    var total_enemies := 0
    for wave: Array in waves:
        total_enemies += wave.size()
    var roster_line := "%d enemy types" % species.size()
    if tier > SCENARIOS.Tier.DIM:
        var previous := SCENARIOS.get_rules(tier - 1)
        var earlier_species := SCENARIOS.species_in(previous.waves)
        var lineup: Array = MONSTERS.lineup()
        var new_enemies := PackedStringArray()
        for index in species:
            if index not in earlier_species:
                new_enemies.append(lineup[MONSTERS.regular_slot(index)].name)
        if not new_enemies.is_empty():
            roster_line += " · Adds " + ", ".join(new_enemies)

    var darkening := roundi(rules.outside_darkening * 100.0)
    var outside_light := "Dim baseline" if darkening == 0 else "%d%% darker than Dim" % darkening
    var damage := "base damage" if rules.boss_damage_percent == 0 else "%+d%% damage" % rules.boss_damage_percent
    return {
        "name": SCENARIOS.TIER_NAMES[tier],
        "lore": FOREST_SCENARIO_LORE[tier],
        "effects": [
            "%d waves · %d regular enemies" % [waves.size(), total_enemies],
            roster_line,
            "Leshen · %d HP · %s" % [rules.boss_health, damage],
            "Forward vision · %d° · %.1f s turn delay" % [rules.cone_degrees, rules.turn_delay],
            "Outside perception · %s" % outside_light,
            "Inside perception · Dim lighting",
        ],
    }

static func describe(tier: int) -> Dictionary:
    var rules := SCENARIOS.get_rules(tier)
    return {
        "wave_count": rules.waves.size(), "monsters": forest_roster(rules.waves), "boss": leshen_profile(rules),
        "preview_tint": rules.preview_tint,
    }
