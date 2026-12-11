extends RefCounted

static func prepare(entry: Node, index: int = 0) -> bool:
    var selection: Control = entry.selection
    var id = selection.local_player_id
    if not selection.selection_state.choose(id, index) or not selection.selection_state.set_ready(id, true):
        return false
    return await wait_for_entry(entry)

static func wait_for_loading_view(entry: Node) -> bool:
    var deadline := Time.get_ticks_msec() + 3000
    while not is_instance_valid(entry.loading_view) and Time.get_ticks_msec() < deadline:
        await entry.get_tree().process_frame
    return is_instance_valid(entry.loading_view)

static func wait_for_entry(entry: Node) -> bool:
    var transition = entry.get_node("/root/HUDTransition")
    for frame in range(1200):
        if entry.selection == null and not transition.active:
            await entry.get_tree().process_frame
            return is_instance_valid(entry.stage) and is_instance_valid(entry.encounter) and not entry.encounter.preparing_navigation
        if entry.selection != null and entry.selection.selection_state.phase == "selection":
            return false
        await entry.get_tree().process_frame
    return false
