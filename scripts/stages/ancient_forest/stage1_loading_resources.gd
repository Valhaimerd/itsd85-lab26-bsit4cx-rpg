extends RefCounted

const CATALOG = preload("res://scripts/character_catalog.gd")
const TERRAIN := "res://assets/terrain/qa_v2/"
const CINEMATIC = preload("res://scripts/stages/ancient_forest/stage1_cinematic.gd")
const MAP_TEXTURES := [
    "far_forest_v1_pixel_test.png", "near_forest_v2_pixel_test.png", "near_forest_variant2_pixel_test.png",
    "soil_0_pixel_test.png", "soil_1_pixel_test.png", "flat_0_pixel_test.png", "flat_1_pixel_test.png",
    "flat_2_pixel_test.png", "platform_1_pixel_test.png", "slope_0_v5_pixel_test.png", "slope_1_v5_pixel_test.png",
    "forest_tree_v5_0_pixel_more.png", "forest_tree_v5_1_pixel_more.png", "forest_tree_v5_3_pixel_more.png",
    "forest_ferns_0_qa.png", "forest_ferns_1_qa.png", "forest_ferns_2_qa.png",
    "forest_grass_0_qa.png", "forest_grass_1_qa.png", "forest_grass_2_qa.png",
    "forest_shrubs_0_qa.png", "forest_shrubs_1_qa.png", "forest_shrubs_2_qa.png",
    "forest_mushrooms_0_pixel_test.png", "forest_mushrooms_1_pixel_test.png", "forest_mushrooms_2_pixel_test.png",
    "firefly_qa.png",
]

static func map_paths(scene_path: String) -> PackedStringArray:
    var paths := PackedStringArray([scene_path, CINEMATIC.FOREST, CINEMATIC.BATTLE])
    for texture in MAP_TEXTURES:
        paths.append(TERRAIN + texture)
    return paths

static func character_paths(index: int) -> PackedStringArray:
    if not CATALOG.has_index(index):
        return []
    var body = CATALOG.MANIFEST.read(CATALOG.BODY_MANIFEST)
    var skills = CATALOG.skill_manifest(CATALOG.IDS[index])
    if not body is Dictionary or not skills is Dictionary:
        return []
    var actions: Dictionary = body.get("classes", {}).get(CATALOG.NODE_NAMES[index], {}).get("actions", {})
    var effects: Dictionary = skills.get("assets", {})
    if actions.is_empty() or effects.is_empty():
        return []
    var paths := PackedStringArray([
        CATALOG.actor_path(index), CATALOG.hud_path(index),
    ])
    for spec in actions.values() + effects.values():
        paths.append(spec.path)
    for icon in skills.get("icons", {}).values():
        paths.append(icon.path)
    return paths

static func load_batch(tree: SceneTree, paths: PackedStringArray, report: Callable) -> Dictionary:
    var pending := PackedStringArray()
    var seen := {}
    var failed := false
    for path in paths:
        if seen.has(path):
            continue
        seen[path] = true
        if not ResourceLoader.exists(path) or ResourceLoader.load_threaded_request(path) != OK:
            failed = true
        else:
            pending.append(path)
    var resources := {}
    var total := pending.size()
    # Claim every request even when the caller cancels, so a retry can share in-flight loads.
    while not pending.is_empty():
        var unfinished := PackedStringArray()
        var partial := 0.0
        for path in pending:
            var progress: Array = []
            var status := ResourceLoader.load_threaded_get_status(path, progress)
            if status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
                unfinished.append(path)
                partial += float(progress[0]) if not progress.is_empty() else 0.0
                continue
            var resource := ResourceLoader.load_threaded_get(path)
            if status != ResourceLoader.THREAD_LOAD_LOADED or resource == null:
                failed = true
            else:
                resources[path] = resource
        pending = unfinished
        if not failed and report.is_valid():
            report.call((resources.size() + partial) / total)
        if not pending.is_empty():
            await tree.process_frame
    return {} if failed else resources
