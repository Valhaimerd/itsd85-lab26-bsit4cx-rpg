extends RefCounted

# Hand-authored for qa_terrain_geometry.gd, in scene units.
static func build():
    var routes = preload("res://scripts/platform_route_graph.gd").new()
    for column in range(-3, 33):
        var x: float = column * 128.0 + 64.0
        var y := 432.0
        if x >= 256.0 and x < 384.0: y = 432.0 - (x - 256.0)
        elif x >= 384.0 and x < 512.0: y = 304.0
        elif x >= 512.0 and x < 640.0: y = 304.0 + (x - 512.0)
        routes.add_surface_point(column + 3, Vector2(x, y))
    for id in range(35): routes.connect_transition(id, id + 1, "walk", true)
    for column in [5, 6]:
        var id: int = 100 + column
        routes.add_surface_point(id, Vector2(column * 128.0 + 64.0, 560.0))
        routes.connect_transition(column + 3, id, "drop")
        routes.connect_transition(id, column + 3, "jump")
    routes.connect_transition(105, 106, "walk", true)
    return routes
