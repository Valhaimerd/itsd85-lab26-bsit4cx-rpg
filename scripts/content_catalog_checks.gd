extends RefCounted

const CLASSES = preload("res://scripts/character_catalog.gd")
const MONSTERS = preload("res://scripts/forest_monster_catalog.gd")
const BIOMES = preload("res://scripts/biome_catalog.gd")
const STATS = preload("res://scripts/character_base_stats.gd")
const MAP_DETAILS = preload("res://scripts/stages/ancient_forest/map_details_data.gd")

static func id_errors(kind: String, ids: Array) -> PackedStringArray:
    var errors := PackedStringArray()
    var seen := {}
    for id in ids:
        if String(id).is_empty() or seen.has(id):
            errors.append("%s has an empty or duplicate ID '%s'." % [kind, id])
        seen[id] = true
    return errors

static func resource_error(owner: String, path: String, sha256 := "") -> String:
    if not path.begins_with("res://") or not ResourceLoader.exists(path):
        return "%s has a missing resource '%s'." % [owner, path]
    # Exported textures use import remaps. Verify source bytes when the source is present.
    if not sha256.is_empty() and FileAccess.file_exists(path) and FileAccess.get_sha256(path) != sha256:
        return "%s has the wrong revision at '%s'." % [owner, path]
    return ""

static func check_resource(errors: PackedStringArray, owner: String, path: String, sha256 := "") -> void:
    var error := resource_error(owner, path, sha256)
    if not error.is_empty():
        errors.append(error)

static func scenario_errors(id: String, waves: Array, monster_ids: Array = MONSTERS.IDS) -> PackedStringArray:
    var errors := PackedStringArray()
    for wave_index in waves.size():
        var wave = waves[wave_index]
        if not wave is Array or wave.is_empty():
            errors.append("%s has an empty or invalid wave %d." % [id, wave_index + 1])
            continue
        for index in wave:
            if not index is int or MONSTERS.regular_slot(index) not in range(monster_ids.size()):
                errors.append("%s wave %d has unknown species index %s." % [id, wave_index + 1, index])
    return errors

static func class_errors() -> PackedStringArray:
    var errors := id_errors("Classes", CLASSES.IDS)
    errors.append_array(id_errors("Display order", CLASSES.DISPLAY_ORDER))
    var count := CLASSES.IDS.size()
    for field in [CLASSES.NAMES, CLASSES.NODE_NAMES, CLASSES.SKILL_NAMES, CLASSES.DISPLAY_ORDER,
            CLASSES.LORE, CLASSES.PORTRAIT_CROP_ORIGINS,
            STATS.HEALTH, STATS.MAGIC_DAMAGE, STATS.PHYSICAL_DAMAGE]:
        if field.size() != count:
            errors.append("Class catalog metadata and stats must cover all %d classes." % count)
            return errors
    check_resource(errors, "Character preview", CLASSES.IDLE_LINEUP)
    var body = CLASSES.MANIFEST.read(CLASSES.BODY_MANIFEST)
    if not body is Dictionary:
        errors.append("Invalid class body manifest %s." % CLASSES.BODY_MANIFEST)
        return errors
    for index in count:
        var id: StringName = CLASSES.IDS[index]
        if id not in CLASSES.DISPLAY_ORDER:
            errors.append("Display order is missing class '%s'." % id)
        check_resource(errors, id, CLASSES.actor_path(index))
        check_resource(errors, id, CLASSES.hud_path(index))
        var class_art: Dictionary = body.get("classes", {}).get(CLASSES.NODE_NAMES[index], {})
        if class_art.has("default_portrait"):
            _check_specs(errors, id, {"default_portrait": class_art.default_portrait})
        var actions: Dictionary = class_art.get("actions", {})
        var required := ["idle", "move", "jump", "fall", "sneak", "stand_up", "dash", "down", "downed_loop", "revived", "ghost_float"]
        required.append_array(["kick", "bow_draw", "aim_hold_forward", "aim_hold_up", "aim_hold_down", "bow_release"] if id == &"archer" else ["attack"])
        for action in required:
            if not actions.has(action):
                errors.append("%s is missing body action '%s'." % [id, action])
        _check_specs(errors, id, actions)
        var skills = CLASSES.skill_manifest(id)
        if not skills is Dictionary or skills.get("assets", {}).is_empty():
            errors.append("%s is missing its skill manifest or effect assets." % id)
            continue
        _check_specs(errors, id, skills.assets)
        var icons: Dictionary = skills.get("icons", {})
        _check_specs(errors, id, icons)
        for row in CLASSES.SKILL_NAMES[index].size():
            if CLASSES.icon_path(index, row, icons).is_empty():
                errors.append("%s is missing the icon for '%s'." % [id, CLASSES.SKILL_NAMES[index][row]])
    return errors

static func _check_specs(errors: PackedStringArray, owner: String, specs: Dictionary) -> void:
    for key in specs:
        var spec = specs[key]
        if not spec is Dictionary:
            errors.append("%s has an invalid specification for '%s'." % [owner, key])
            continue
        check_resource(errors, "%s/%s" % [owner, key], spec.get("path", ""), spec.get("sha256", ""))

static func monster_errors(rows: Variant) -> PackedStringArray:
    var errors := MONSTERS.registry_errors(rows)
    if not errors.is_empty():
        return errors
    var lineup := MONSTERS.ordered_entries(rows)
    for slot in lineup.size():
        var entry: Dictionary = lineup[slot]
        var wire_index := slot + int(slot >= MONSTERS.LESHEN_INDEX)
        if not MAP_DETAILS.FOREST_PROFILES.has(wire_index):
            errors.append("%s has no map preview profile." % entry.id)
        if not MONSTERS.VITALS.has(entry.id):
            errors.append("%s has no base health and movement speed." % entry.id)
        check_resource(errors, entry.id, entry.get("controller", ""))
        for action in MONSTERS.required_clips(entry):
            var clip: Dictionary = entry.get("clips", {}).get(action, {})
            check_resource(errors, "%s/%s" % [entry.id, action], clip.get("path", ""))
            if float(clip.get("ms", 0)) <= 0.0 or int(clip.get("count", 0)) <= 0:
                errors.append("%s/%s has invalid frame timing or count." % [entry.id, action])
    return errors

static func biome_errors(id: String, entry: Dictionary) -> PackedStringArray:
    var errors := PackedStringArray()
    for key in ["entry_scene", "world_scene", "preview"]:
        check_resource(errors, "%s/%s" % [id, key], entry.get(key, ""))
    var scenarios: Script = entry.get("scenarios")
    if scenarios == null or entry.get("loading_resources") == null:
        errors.append("%s is missing scenario rules or its loading resource owner." % id)
        return errors
    for tier in scenarios.TIER_NAMES.size():
        errors.append_array(scenario_errors("%s/%s" % [id, scenarios.TIER_NAMES[tier]], scenarios.get_rules(tier).waves))
    return errors
