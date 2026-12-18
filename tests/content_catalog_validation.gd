extends SceneTree

const CHECKS = preload("res://scripts/content_catalog_checks.gd")
const CLASSES = preload("res://scripts/character_catalog.gd")
const MONSTERS = preload("res://scripts/forest_monster_catalog.gd")
const BIOMES = preload("res://scripts/biome_catalog.gd")
const SELECTION = preload("res://scenes/ui/character_selection/CharacterSelectionPreview.tscn")

func _initialize() -> void:
    run.call_deferred()

func run() -> void:
    var errors := CHECKS.class_errors()
    var raw_lineup = MONSTERS.MANIFEST.read(MONSTERS.LINEUP_PATH)
    errors.append_array(CHECKS.monster_errors(raw_lineup))
    for id in BIOMES.ENTRIES:
        errors.append_array(CHECKS.biome_errors(id, BIOMES.get_entry(id)))
    if not errors.is_empty():
        for error in errors:
            printerr(error)
        quit(1)
        return
    if not check(CLASSES.IDS.slice(0, 8) == [&"warrior", &"rogue", &"archer", &"paladin", &"priest",
            &"fire_mage", &"frost_mage", &"arcane_mage"], "Protocol revision 1 class indices changed."):
        return
    if not check(CHECKS.id_errors("Test classes", ["sample", "sample"]).size() == 1, "Duplicate class was accepted."):
        return
    if not check(CHECKS.scenario_errors("Rehearsal", [[100]]).size() == 1, "Missing wave species was accepted."):
        return
    var duplicate_lineup: Array = raw_lineup.duplicate(true)
    duplicate_lineup.append(duplicate_lineup[0])
    if not check(not CHECKS.monster_errors(duplicate_lineup).is_empty(), "Duplicate monster ID was accepted."):
        return
    var missing_art: Array = raw_lineup.duplicate(true)
    missing_art[0].clips.idle.path = "res://assets/missing-monster-version.png"
    if not check(not CHECKS.monster_errors(missing_art).is_empty(), "Missing monster art was accepted."):
        return
    var reversed: Array = raw_lineup.duplicate()
    reversed.reverse()
    var ordered := MONSTERS.ordered_entries(reversed)
    for index in MONSTERS.IDS.size():
        if not check(ordered[index].id == MONSTERS.IDS[index], "JSON order changed a monster's wire index."):
            return

    var selection := SELECTION.instantiate()
    root.add_child(selection)
    var body: Dictionary = CLASSES.MANIFEST.read(CLASSES.BODY_MANIFEST)
    for index in CLASSES.IDS.size():
        if not check(selection.selection_state.choose(selection.local_player_id, index), "Class selection failed."):
            return
        var icons: Dictionary = CLASSES.skill_manifest(CLASSES.IDS[index]).icons
        var idle := selection.previews[index].get_frame_texture(&"idle", 0) as AtlasTexture
        if not check(idle.atlas.resource_path == body.classes[CLASSES.NODE_NAMES[index]].actions.idle.path,
                "Preview used the wrong idle sheet for %s." % CLASSES.IDS[index]):
            return
        var shown_portrait := selection.portraits[index].get_node("Portrait").texture as AtlasTexture
        var portrait_spec: Dictionary = body.classes[CLASSES.NODE_NAMES[index]].default_portrait
        if not check(shown_portrait != null and shown_portrait.atlas.resource_path == portrait_spec.path,
                "Preview used the wrong default portrait for %s." % CLASSES.IDS[index]):
            return
        var bounds: Array = portrait_spec.crop
        if not check(shown_portrait.region == Rect2(bounds[0], bounds[1], bounds[2], bounds[3]),
                "Preview used the wrong face crop for %s." % CLASSES.IDS[index]):
            return
        var fallback := CLASSES.default_portrait(index, {}, selection.previews[index]) as AtlasTexture
        if not check(fallback != null and fallback.atlas == idle.atlas and fallback.region.size == Vector2(32, 32),
                "Missing default portrait must fall back to the idle crop for %s." % CLASSES.IDS[index]):
            return
        var class_key: String = CLASSES.NODE_NAMES[index]
        var idle_only := {"classes": {class_key: {"actions": body.classes[class_key].actions}}}
        var hud_fallback := CLASSES.default_portrait(index, idle_only) as AtlasTexture
        if not check(hud_fallback != null and hud_fallback.atlas == idle.atlas and hud_fallback.region == fallback.region,
                "HUD and selection must share the idle fallback for %s." % CLASSES.IDS[index]):
            return
        for row in CLASSES.SKILL_NAMES[index].size():
            var shown: Texture2D = selection.rows[row].get_node("Icon").texture
            if not check(shown != null and shown.resource_path == CLASSES.icon_path(index, row, icons),
                    "Preview used the wrong icon for %s." % CLASSES.IDS[index]):
                return
    selection.queue_free()
    await process_frame
    print("CONTENT_CATALOG_OK")
    quit()

func check(ok: bool, message: String) -> bool:
    if not ok:
        printerr(message)
        quit(1)
    return ok
