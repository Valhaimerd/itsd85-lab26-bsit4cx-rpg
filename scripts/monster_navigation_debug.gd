extends Node2D

var navigation: RefCounted
var enabled := false

func _ready() -> void:
    z_index = 30
    set_process(false)

func _unhandled_key_input(event: InputEvent) -> void:
    if not OS.is_debug_build() or not event is InputEventKey:
        return
    if event.physical_keycode == KEY_F8 and event.pressed and not event.echo:
        enabled = not enabled
        set_process(enabled)
        queue_redraw()
        get_viewport().set_input_as_handled()

func _process(_delta: float) -> void:
    queue_redraw()

func _draw() -> void:
    if not enabled or navigation == null:
        return
    var profile_drawn := false
    for navigator in get_tree().get_nodes_in_group("monster_path_agents"):
        if navigator.navigation != navigation or not is_instance_valid(navigator.body):
            continue
        if "alive" in navigator.body and not navigator.body.alive:
            continue
        if not profile_drawn and navigation.has_method("debug_graph"):
            var graph = navigation.debug_graph(navigator.profile)
            if graph != null:
                for item: Dictionary in graph.points:
                    draw_circle(to_local(item.position), 2.0, Color("89d9c7"))
                for edge: Dictionary in graph.transitions.values():
                    if edge.kind != "walk":
                        draw_line(to_local(edge.start), to_local(edge.position), Color(0.28, 0.71, 0.8, 0.32), 1.0)
                profile_drawn = true
        var start := to_local(navigator.foot())
        for step: Dictionary in navigator.route:
            var finish := to_local(step.position)
            var color := Color("efcf73") if navigation.step_clear(navigator.profile, step) else Color("ee6f68")
            draw_line(start, finish, color, 3.0)
            start = finish
        var label := String(navigator.route_status)
        if not navigator.last_failure.is_empty():
            label += " · " + navigator.last_failure
        draw_string(ThemeDB.fallback_font, to_local(navigator.foot()) + Vector2(0, -15), label,
            HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("fff0c3"))

