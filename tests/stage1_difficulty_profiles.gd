extends SceneTree

func _initialize() -> void:
    run.call_deferred()

func run() -> void:
    var scenarios = load("res://scripts/stages/ancient_forest/stage1_scenarios.gd")
    if scenarios == null:
        push_error("Ancient Forest scenario data is missing")
        quit(1)
        return
    var progress = load("res://scripts/solo_stage_progress.gd")
    var path := OS.get_environment("TEMP").path_join("stage1-difficulty-%d.cfg" % OS.get_process_id())
    assert(progress.highest_unlocked_ancient_forest_tier(path) == 0)
    var direct_entry = load("res://scenes/stages/ancient_forest/Stage1Entry.tscn").instantiate()
    direct_entry.progress_path = path
    direct_entry.difficulty_tier = 2
    root.add_child(direct_entry)
    assert(direct_entry.difficulty_tier == 0, "A direct launch must enforce tier locks")
    direct_entry.free()
    var legacy := ConfigFile.new()
    legacy.set_value("solo", "ancient_forest_cleared", true)
    assert(legacy.save(path) == OK)
    assert(progress.ancient_forest_cleared(path) and progress.highest_unlocked_ancient_forest_tier(path) == 0)
    assert(progress.allowed_ancient_forest_tier(2, path) == 0)
    assert(progress.record_ancient_forest_clear(path, 1) == ERR_INVALID_PARAMETER)
    assert(progress.record_ancient_forest_clear(path, 0) == OK)
    assert(progress.highest_unlocked_ancient_forest_tier(path) == 1)
    assert(progress.allowed_ancient_forest_tier(1, path) == 1 and progress.allowed_ancient_forest_tier(2, path) == 0)
    assert(progress.record_ancient_forest_clear(path, 1) == OK)
    assert(progress.highest_unlocked_ancient_forest_tier(path) == 2)
    assert(progress.record_ancient_forest_clear(path, 2) == OK)
    assert(progress.record_ancient_forest_clear(path, 0) == OK)
    var reloaded := ConfigFile.new()
    assert(reloaded.load(path) == OK and reloaded.get_value("solo", "ancient_forest_highest_cleared_tier") == 2)
    reloaded.set_value("solo", "ancient_forest_highest_cleared_tier", 99)
    assert(reloaded.save(path) == OK)
    assert(progress.ancient_forest_cleared(path) and progress.highest_unlocked_ancient_forest_tier(path) == 0)
    assert(DirAccess.remove_absolute(path) == OK)

    var expected_counts := [
        [3, 4, 5, 6, 7, 8, 9, 10],
        [5, 5, 6, 6, 7, 7, 8, 8, 9, 9, 10, 10],
        [6, 6, 6, 7, 7, 7, 8, 8, 8, 9, 9, 9, 10, 10, 10],
    ]
    var expected_hits := [[14, 10, 20], [17, 12, 24], [20, 14, 28]]
    var strength_by_species := [2, 6, 1, 4, 7, 5, 8, 9, 10, 3]
    var strength_order := [2, 0, 9, 3, 5, 1, 4, 6, 7, 8]
    for tier in range(3):
        var rules: Dictionary = scenarios.get_rules(tier)
        var counts := []
        var previous_average := 0.0
        var wolves := 0
        for wave: Array in rules.waves:
            counts.append(wave.size())
            var heavy := wave.count(6) + wave.count(7) + wave.count(8)
            assert(heavy <= 1)
            wolves += wave.count(0)
            var strength := 0
            for species: int in wave:
                strength += strength_by_species[species]
            var average := float(strength) / wave.size()
            assert(average > previous_average, "The average roster strength should increase each wave")
            previous_average = average
        assert(counts == expected_counts[tier])
        var species_by_tier: Array = scenarios.species_in(rules.waves)
        var type_count: int = [5, 7, 10][tier]
        for species in strength_order.slice(0, type_count):
            assert(species_by_tier.has(species))
        assert(species_by_tier.size() == type_count, "Scenario roster exceeds its approved number of regular types")
        assert(wolves <= [7, 8, 6][tier])
        assert(rules.boss_health == [600, 800, 1000][tier], "Incorrect Leshen HP for the selected scenario")
        assert(rules.live_cap == [4, 5, 6][tier] and rules.boss_add_cap == [2, 3, 3][tier])
        assert(rules.cone_degrees == [140, 134, 128][tier] and is_equal_approx(rules.turn_delay, [0.1, 0.2, 0.3][tier]))
        var hits := []
        for base in [14, 10, 20]:
            hits.append(scenarios.scale_boss_damage(base, rules.boss_damage_percent))
        assert(hits == expected_hits[tier])
        rules.waves[0].clear()
        assert(scenarios.get_rules(tier).waves[0].size() == counts[0])
    assert(scenarios.normalize_tier(-1) == 0 and scenarios.normalize_tier(3) == 0)
    var dim_waves: Array = scenarios.get_rules(scenarios.Tier.DIM).waves
    assert(dim_waves[5] == [9, 0, 3, 5, 2, 5, 9, 3])
    assert(dim_waves[6] == [9, 5, 3, 5, 0, 9, 3, 9, 5])
    assert(dim_waves[7] == [9, 3, 5, 9, 3, 5, 9, 3, 9, 5])
    assert(scenarios.get_rules(scenarios.Tier.DARK).waves[10] == [3, 1, 5, 4, 9, 4, 3, 1, 5, 5])
    print("STAGE1_DIFFICULTY_PROFILES_AND_UNLOCKS_OK")
    quit()
