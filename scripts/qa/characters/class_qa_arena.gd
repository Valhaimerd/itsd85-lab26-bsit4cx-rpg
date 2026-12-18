extends Node

const CATALOG = preload("res://scripts/character_catalog.gd")
const GEOMETRY = preload("res://scripts/qa_terrain_geometry.gd")
const CHARACTER_PICKER = preload("res://scenes/ui/character_selection/CharacterSelectionPreview.tscn")

const FIXTURE_PATHS := {
    &"warrior": "res://tests/fixtures/class_qa/WarriorSkillQA.tscn",
    &"rogue": "res://tests/fixtures/class_qa/RogueSkillQA.tscn",
    &"archer": "res://tests/fixtures/class_qa/ArcherSkillQA.tscn",
    &"paladin": "res://tests/fixtures/class_qa/PaladinSkillQA.tscn",
    &"priest": "res://tests/fixtures/class_qa/PriestSkillQA.tscn",
    &"fire_mage": "res://tests/fixtures/class_qa/FireMageSkillQA.tscn",
    &"frost_mage": "res://tests/fixtures/class_qa/FrostMageSkillQA.tscn",
    &"arcane_mage": "res://tests/fixtures/class_qa/ArcaneMageSkillQA.tscn",
}

# Automated fixtures can seed a class before adding the arena to the tree.
var initial_class := -1
var active: Node2D
var selected := -1
var picker: Control
var choose_button: Button
var picker_layer: CanvasLayer
var previous_pause := false
var confirm_pending := false
var suspended_menu: CanvasLayer
var suspended_menu_mode: ProcessMode
var suspended_menu_visible := true

func _ready() -> void:
    process_mode = Node.PROCESS_MODE_ALWAYS
    picker_layer = CanvasLayer.new()
    picker_layer.layer = 100
    add_child(picker_layer)
    var landing := CenterContainer.new()
    landing.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    landing.mouse_filter = Control.MOUSE_FILTER_IGNORE
    picker_layer.add_child(landing)
    choose_button = Button.new()
    choose_button.text = "Choose Character"
    choose_button.custom_minimum_size = Vector2(220, 54)
    preload("res://scripts/ui/ui_sound.gd").bind_button(choose_button)
    choose_button.pressed.connect(_open_picker.call_deferred)
    landing.add_child(choose_button)
    if CATALOG.has_index(initial_class):
        switch_class(initial_class)
    if active != null:
        choose_button.hide()
    else:
        _open_picker()

func _input(event: InputEvent) -> void:
    if event.is_action_pressed(&"qa_choose_character"):
        get_viewport().set_input_as_handled()
        _open_picker.call_deferred()

func _open_picker() -> void:
    if is_instance_valid(picker):
        return
    previous_pause = get_tree().paused
    if is_instance_valid(active):
        active.get_node("SkillHUD").cancel_pointer_inputs()
        active._clear_local_aim()
        suspended_menu = active.get_node_or_null("InGameOverlayQA") as CanvasLayer
        if suspended_menu != null:
            suspended_menu_mode = suspended_menu.process_mode
            suspended_menu_visible = suspended_menu.visible
            suspended_menu.process_mode = Node.PROCESS_MODE_DISABLED
            suspended_menu.hide()
    _release_gameplay_actions()
    get_tree().paused = true
    choose_button.hide()
    var available: Array[int] = []
    for index in CATALOG.IDS.size():
        if ResourceLoader.exists(_fixture_path(index), "PackedScene"):
            available.append(index)
    picker = CHARACTER_PICKER.instantiate()
    picker.configure_practice(available, selected)
    picker.practice_confirmed.connect(_queue_confirm)
    picker.selection_cancelled.connect(_close_picker.call_deferred)
    picker_layer.add_child(picker)

func _queue_confirm(class_id: StringName) -> void:
    if confirm_pending:
        return
    confirm_pending = true
    _confirm_class.call_deferred(class_id)

func _confirm_class(class_id: StringName) -> void:
    confirm_pending = false
    if not is_instance_valid(picker):
        return
    var index := CATALOG.IDS.find(class_id)
    var menu_owned_pause: bool = is_instance_valid(suspended_menu) and suspended_menu.paused_by_menu
    var previous := selected
    switch_class(index)
    if index < 0 or selected != index or active == null:
        picker.show_practice_error()
        return
    _close_picker()
    if previous != selected and menu_owned_pause:
        var menu = active.get_node("InGameOverlayQA")
        get_tree().paused = false
        menu.open_menu()

func _close_picker() -> void:
    if not is_instance_valid(picker):
        return
    picker.free()
    picker = null
    if is_instance_valid(suspended_menu):
        suspended_menu.process_mode = suspended_menu_mode
        suspended_menu.visible = suspended_menu_visible
    suspended_menu = null
    _release_gameplay_actions()
    get_tree().paused = previous_pause
    choose_button.visible = not is_instance_valid(active)
    if choose_button.visible:
        choose_button.grab_focus()

func _exit_tree() -> void:
    if is_instance_valid(picker):
        get_tree().paused = previous_pause and not (is_instance_valid(suspended_menu) and suspended_menu.paused_by_menu)
        _release_gameplay_actions()

func _release_gameplay_actions() -> void:
    for action in InputMap.get_actions():
        if action.begins_with("qa_") and action != &"qa_choose_character":
            Input.action_release(action)

func switch_class(index: int) -> void:
    if not CATALOG.has_index(index) or index == selected:
        return
    var replacement := _instantiate_class(index)
    if replacement == null:
        return
    if not replacement.prepare_practice_body(index):
        replacement.free()
        return
    var saved_position: Vector2 = GEOMETRY.SPAWN
    var saved_facing := 1
    if is_instance_valid(active):
        if is_instance_valid(active.body):
            saved_position = active.body.global_position
            saved_facing = active.facing
        active.free()

    selected = index
    active = replacement
    active.qa_class_selection_managed = true
    active.process_mode = Node.PROCESS_MODE_PAUSABLE
    add_child(active)
    active.body.global_position = saved_position
    active.body.velocity = Vector2.ZERO
    active.facing = saved_facing
    _setup_active_class()
    var menu = active.get_node_or_null("InGameOverlayQA")
    if menu != null:
        menu.practice_change_requested.connect(_open_picker.call_deferred)
        menu.practice_class_selection = true

func _fixture_path(index: int) -> String:
    return FIXTURE_PATHS.get(CATALOG.IDS[index], "")

func _instantiate_class(index: int) -> Node2D:
    var path := _fixture_path(index)
    if not ResourceLoader.exists(path, "PackedScene"):
        return null
    var fixture := load(path) as PackedScene
    return fixture.instantiate() as Node2D if fixture != null else null

func _setup_active_class() -> void:
    pass
