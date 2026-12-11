extends RefCounted

# World anchors for the approved Stage1 spawn candidates.
const CELLS := [Vector2i(4, 10), Vector2i(9, 10), Vector2i(15, 10),
    Vector2i(20, 10), Vector2i(25, 8), Vector2i(32, 10), Vector2i(37, 10),
    Vector2i(48, 10), Vector2i(48, 12), Vector2i(56, 10), Vector2i(61, 9)]

static func id(cell: Vector2i) -> int:
    return cell.y * 64 + cell.x

static func build(stage: Node2D, max_jump: float) -> RefCounted:
    var routes = preload("res://scripts/platform_route_graph.gd").new()
    var columns: Array[Array] = []
    for x in range(64):
        var surfaces := []
        var covered := false
        for y in range(stage.GRID.size()):
            var cell := Vector2i(x, y)
            var kind: String = stage.GRID[y][x]
            if cell == stage.EDGE_PLATFORM:
                # The upper lip and the slope underneath occupy the same grid cell.
                var upper_id: int = id(cell) + stage.GRID.size() * 64
                var top := y * 128.0
                routes.add_surface_point(upper_id, Vector2((x + 0.5) * 128, top))
                surfaces.append({"id": upper_id, "left": top, "right": top, "platform": true})
            if kind == ".":
                covered = false
                continue
            if covered and kind != "=":
                continue
            var left := y * 128.0 + (128.0 if kind == "/" else 0.0)
            var right := y * 128.0 + (128.0 if kind == "\\" else 0.0)
            routes.add_surface_point(id(cell), Vector2((x + 0.5) * 128, (left + right) / 2.0))
            surfaces.append({"id": id(cell), "left": left, "right": right, "platform": kind == "="})
            covered = kind != "="
        columns.append(surfaces)
    for x in range(columns.size()):
        var surfaces := columns[x]
        for i in range(surfaces.size()):
            var surface: Dictionary = surfaces[i]
            if surface.platform and i + 1 < surfaces.size():
                var lower: Dictionary = surfaces[i + 1]
                routes.connect_transition(surface.id, lower.id, "drop")
                if lower.left - surface.left <= max_jump and lower.right - surface.right <= max_jump:
                    routes.connect_transition(lower.id, surface.id, "jump")
            if x + 1 >= columns.size():
                continue
            for neighbor in columns[x + 1]:
                var gap: float = neighbor.left - surface.right
                if is_zero_approx(gap):
                    routes.connect_transition(surface.id, neighbor.id, "walk", true)
                elif absf(gap) <= max_jump:
                    var high: int = surface.id if gap > 0 else neighbor.id
                    var low: int = neighbor.id if gap > 0 else surface.id
                    routes.connect_transition(low, high, "jump")
                    routes.connect_transition(high, low, "fall")
    return routes
