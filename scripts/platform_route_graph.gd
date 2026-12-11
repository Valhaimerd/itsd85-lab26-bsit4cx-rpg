extends RefCounted

class WeightedGraph extends AStar2D:
    var costs: Dictionary = {}
    var reject_edge: Callable

    func _compute_cost(from_id: int, to_id: int) -> float:
        return costs.get(Vector2i(from_id, to_id), get_point_position(from_id).distance_to(get_point_position(to_id)))

    func _estimate_cost(_from_id: int, _to_id: int) -> float:
        return 0.0

    func _filter_neighbor(from_id: int, neighbor_id: int) -> bool:
        return reject_edge.is_valid() and reject_edge.call(Vector2i(from_id, neighbor_id))

var graph := WeightedGraph.new()
var kinds: Dictionary = {}
var transitions: Dictionary = {}
var points: Array[Dictionary] = []
var walk_components := PackedInt32Array()

func add_surface_point(id: int, point: Vector2) -> void:
    graph.add_point(id, point)

func connect_transition(from_id: int, to_id: int, kind: String, bidirectional := false) -> void:
    assert(kind in ["walk", "jump", "drop", "fall"])
    graph.connect_points(from_id, to_id, bidirectional)
    kinds[Vector2i(from_id, to_id)] = kind
    if bidirectional:
        kinds[Vector2i(to_id, from_id)] = kind

func add_step(from_id: int, to_id: int, step: Dictionary, cost: float) -> void:
    var edge := Vector2i(from_id, to_id)
    if graph.costs.has(edge) and graph.costs[edge] <= cost: return
    connect_transition(from_id, to_id, step.kind)
    step.edge = edge
    transitions[edge] = step
    graph.costs[edge] = cost

func find_route(start: Vector2, destination: Vector2) -> Array[Dictionary]:
    if graph.get_point_count() == 0: return []
    return find_steps(graph.get_closest_point(start), graph.get_closest_point(destination))

func find_steps(start: int, destination: int, reject_edge := Callable()) -> Array[Dictionary]:
    graph.neighbor_filter_enabled = reject_edge.is_valid()
    graph.reject_edge = reject_edge
    var ids := graph.get_id_path(start, destination)
    graph.reject_edge = Callable()
    graph.neighbor_filter_enabled = false
    var result: Array[Dictionary] = []
    for i in range(1, ids.size()):
        var edge := Vector2i(ids[i - 1], ids[i])
        if transitions.has(edge):
            result.append(transitions[edge].duplicate())
        else:
            result.append({"position": graph.get_point_position(ids[i]), "kind": kinds[edge]})
    return result

func mark_walk_components() -> void:
    walk_components.resize(points.size())
    walk_components.fill(-1)
    for id in points.size():
        if walk_components[id] != -1: continue
        var pending := PackedInt32Array([id])
        walk_components[id] = id
        var index := 0
        while index < pending.size():
            for neighbor in graph.get_point_connections(pending[index]):
                if walk_components[neighbor] != -1 or kinds[Vector2i(pending[index], neighbor)] != "walk": continue
                if kinds.get(Vector2i(neighbor, pending[index])) != "walk": continue
                walk_components[neighbor] = id
                pending.append(neighbor)
            index += 1
