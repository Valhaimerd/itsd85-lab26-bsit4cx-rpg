extends RefCounted

const COLUMN := 128.0
const POINT_SPACING := 32.0
const CONTACT_EPSILON := 0.1

func read_terrain(terrain: Node2D) -> Dictionary:
    var geometry := {"columns": {}, "surfaces": [], "collider_count": 0}
    _read_children(terrain, geometry)
    return geometry

func _read_children(node: Node, geometry: Dictionary) -> void:
    if node is StaticBody2D and not node.is_in_group("monster_navigation_obstacle"):
        for collider: Dictionary in read_body(node):
            collider.index = geometry.collider_count
            geometry.collider_count += 1
            for column in range(_column(collider.bounds.position.x), _column(collider.bounds.end.x) + 1):
                if not geometry.columns.has(column): geometry.columns[column] = []
                geometry.columns[column].append(collider)
            for face: Dictionary in collider.faces:
                geometry.surfaces.append(face)
    for child: Node in node.get_children():
        _read_children(child, geometry)

func read_body(body: StaticBody2D) -> Array[Dictionary]:
    var result: Array[Dictionary] = []
    if not body.is_inside_tree() or body.is_queued_for_deletion() or body.collision_layer == 0:
        return result
    if body.process_mode == Node.PROCESS_MODE_DISABLED and body.disable_mode == CollisionObject2D.DISABLE_MODE_REMOVE:
        return result
    for child: Node in body.get_children():
        var vertices := PackedVector2Array()
        var one_way := false
        var one_way_up := Vector2.UP
        if child is CollisionShape2D and not child.disabled and child.shape is RectangleShape2D:
            var half: Vector2 = child.shape.size * 0.5
            vertices = PackedVector2Array([Vector2(-half.x, -half.y), Vector2(half.x, -half.y), half, Vector2(-half.x, half.y)])
            one_way = child.one_way_collision
            one_way_up = -child.global_transform.y.normalized()
        elif child is CollisionPolygon2D and not child.disabled and child.build_mode == CollisionPolygon2D.BUILD_SOLIDS:
            vertices = child.polygon.duplicate()
            one_way = child.one_way_collision
            one_way_up = -child.global_transform.y.normalized()
        if vertices.size() < 3: continue
        for i in vertices.size():
            vertices[i] = child.to_global(vertices[i])
        var convex_parts: Array[PackedVector2Array]
        if _is_convex(vertices):
            convex_parts.append(vertices)
        else:
            convex_parts = Geometry2D.decompose_polygon_in_convex(vertices)
        for polygon in convex_parts:
            result.append(_collider(body, polygon, one_way, one_way_up))
    return result

func _is_convex(vertices: PackedVector2Array) -> bool:
    var side := 0.0
    for i in vertices.size():
        var turn := (vertices[(i + 1) % vertices.size()] - vertices[i]).cross(
            vertices[(i + 2) % vertices.size()] - vertices[(i + 1) % vertices.size()])
        if is_zero_approx(turn): continue
        if side != 0.0 and signf(turn) != side: return false
        side = signf(turn)
    return side != 0.0

func _collider(body: StaticBody2D, vertices: PackedVector2Array, one_way: bool, one_way_up: Vector2) -> Dictionary:
    var bounds := Rect2(vertices[0], Vector2.ZERO)
    var interior := Vector2.ZERO
    for vertex in vertices:
        bounds = bounds.expand(vertex)
        interior += vertex / float(vertices.size())
    var faces: Array[Dictionary] = []
    var axes := PackedVector2Array([Vector2.RIGHT, Vector2.DOWN])
    var support: WeakRef = weakref(body)
    for i in vertices.size():
        var a := vertices[i]
        var b := vertices[(i + 1) % vertices.size()]
        var outward := (b - a).orthogonal().normalized()
        if outward.dot(interior - a) > 0.0: outward = -outward
        if absf(outward.x) > 0.0001 and absf(outward.y) > 0.0001:
            axes.append(outward)
        if outward.y >= -CONTACT_EPSILON or (one_way and outward.dot(one_way_up) < 0.7): continue
        if a.x > b.x:
            var former_a := a
            a = b
            b = former_a
        faces.append({"a": a, "b": b, "normal": outward, "one_way": one_way, "surface": support, "surface_id": body.get_instance_id(), "layer": body.collision_layer})
    var occupied := PackedVector2Array()
    for axis in axes:
        var low := INF
        var high := -INF
        for vertex in vertices:
            var value := axis.dot(vertex)
            low = minf(low, value)
            high = maxf(high, value)
        occupied.append(Vector2(low, high))
    return {"bounds": bounds, "axes": axes, "occupied": occupied, "faces": faces, "one_way": one_way, "surface": support, "surface_id": body.get_instance_id(), "layer": body.collision_layer}

func sample(terrain: Node2D, body_size: Vector2, step := POINT_SPACING) -> Array[Dictionary]:
    return sample_geometry(read_terrain(terrain), {
        "body_size": body_size, "collision_mask": 1, "floor_max_angle": deg_to_rad(50.0)
    }, step)

func sample_geometry(geometry: Dictionary, profile: Dictionary, step := POINT_SPACING) -> Array[Dictionary]:
    var columns := {}
    var starts := {}
    var ends := {}
    var walkable: Array[Dictionary] = []
    for face: Dictionary in geometry.surfaces:
        if not _floor(face.normal, profile) or not (int(face.layer) & int(profile.collision_mask)): continue
        walkable.append(face)
        starts[_face_endpoint(face, face.a)] = true
        ends[_face_endpoint(face, face.b)] = true
    for face in walkable:
        var left: float = face.a.x
        var right: float = face.b.x
        var edge_offset := minf(4.0, (right - left) * 0.5)
        # Sample one lattice across coplanar seams, keeping the actual collider on every point.
        if not ends.has(_face_endpoint(face, face.a)): columns[left + edge_offset] = true
        if not starts.has(_face_endpoint(face, face.b)): columns[right - edge_offset] = true
        for column in range(ceili(left / step), floori(right / step) + 1):
            columns[column * step] = true
    var positions := columns.keys()
    positions.sort()
    var points: Array[Dictionary] = []
    for x: float in positions:
        points.append_array(standing_positions(geometry, profile, x))
    return points

func _face_endpoint(face: Dictionary, position: Vector2) -> Array:
    return [position.snapped(Vector2(0.01, 0.01)), face.normal, face.layer, face.one_way]

func standing_positions(geometry: Dictionary, profile: Dictionary, x: float, expected_y := INF, tolerance := INF, allow_ramp_edge_contact := false) -> Array[Dictionary]:
    var result: Array[Dictionary] = []
    var size: Vector2 = profile.body_size
    var half := size.x * 0.5
    var standing_overlap := minf(4.0, size.x * 0.12)
    var bounded := is_finite(expected_y) and is_finite(tolerance)
    var seen := {}
    for collider in _candidates(geometry, x - half, x + half):
        if not (int(collider.layer) & int(profile.collision_mask)): continue
        if bounded and (collider.bounds.end.y < expected_y - tolerance or collider.bounds.position.y > expected_y + tolerance):
            continue
        for face: Dictionary in collider.faces:
            if not _floor(face.normal, profile): continue
            var slope := absf(face.a.y - face.b.y) > CONTACT_EPSILON
            var overlap := minf(standing_overlap, CONTACT_EPSILON) if allow_ramp_edge_contact and slope else standing_overlap
            var foot_y := _face_y(face, x, half, overlap)
            if not is_finite(foot_y) or (bounded and absf(foot_y - expected_y) > tolerance): continue
            var foot := Vector2(x, foot_y)
            var key := roundi(foot.y * 10.0)
            var centered: bool = x >= face.a.x and x <= face.b.x
            if seen.has(key):
                var other: Dictionary = result[seen[key]]
                if other.centered and not centered: continue
                if other.centered == centered and not other.one_way: continue
            if not sweep(geometry, profile, foot, foot, 0, false, 0.3).is_empty(): continue
            var point := face.duplicate()
            point.position = foot
            point.centered = centered
            point.slope = slope
            if seen.has(key):
                result[seen[key]] = point
            else:
                seen[key] = result.size()
                result.append(point)
    return result

func body_bounds(start: Vector2, finish: Vector2, size: Vector2) -> Rect2:
    var top_left := Vector2(minf(start.x, finish.x) - size.x * 0.5, minf(start.y, finish.y) - size.y)
    var bottom_right := Vector2(maxf(start.x, finish.x) + size.x * 0.5, maxf(start.y, finish.y))
    return Rect2(top_left, bottom_right - top_left)

func walk_breakpoints(geometry: Dictionary, start: Vector2, finish: Vector2, size: Vector2) -> Array:
    var half := size.x * 0.5
    var left := minf(start.x, finish.x)
    var right := maxf(start.x, finish.x)
    var top := minf(start.y, finish.y) - 2.0
    var bottom := maxf(start.y, finish.y) + 2.0
    var points := {}
    for collider in _candidates(geometry, left - half, right + half):
        if collider.bounds.end.y < top or collider.bounds.position.y > bottom: continue
        for face: Dictionary in collider.faces:
            for vertex: Vector2 in [face.a, face.b]:
                for x: float in [vertex.x - half, vertex.x + half]:
                    if x > left and x < right: points[x] = true
    return points.keys()

func sweep(geometry: Dictionary, profile: Dictionary, start: Vector2, finish: Vector2, exempt := 0, use_one_ways := true, inset := 0.0, extra: Array = []) -> Dictionary:
    var bounds := body_bounds(start, finish, profile.body_size)
    var colliders := _candidates(geometry, bounds.position.x, bounds.end.x)
    colliders.append_array(extra)
    var closest := {}
    var first := INF
    var mask: int = profile.collision_mask
    for collider: Dictionary in colliders:
        if collider.surface_id == exempt or not (int(collider.layer) & mask) or not bounds.intersects(collider.bounds, true):
            continue
        var hit: Dictionary
        if collider.one_way:
            if not use_one_ways: continue
            hit = _one_way_hit(collider, profile, start, finish)
        else:
            hit = _solid_hit(collider, profile.body_size, start, finish, inset)
        if hit.is_empty() or hit.time >= first: continue
        first = hit.time
        closest = hit
        closest.surface = collider.surface
        closest.surface_id = collider.surface_id
    return closest

func trajectory_hit(geometry: Dictionary, profile: Dictionary, trace: PackedVector2Array, apex: int, exempt: int, extra: Array) -> Dictionary:
    var size: Vector2 = profile.body_size
    var bounds := body_bounds(trace[0], trace[-1], size).merge(body_bounds(trace[apex], trace[apex], size))
    var colliders := _candidates(geometry, bounds.position.x, bounds.end.x)
    colliders.append_array(extra)
    var candidates: Array[Dictionary] = []
    var mask: int = profile.collision_mask
    for collider: Dictionary in colliders:
        if collider.surface_id != exempt and (int(collider.layer) & mask) and bounds.intersects(collider.bounds, true):
            candidates.append(collider)
    if candidates.is_empty(): return {}
    # Broadphase bounds cover each chunk; overlapping shapes still sweep every physics tick.
    const CHUNK := 6
    for start in range(0, trace.size() - 1, CHUNK):
        var end := mini(start + CHUNK, trace.size() - 1)
        var segment_bounds := body_bounds(trace[start], trace[end], size)
        if apex > start and apex < end:
            segment_bounds = segment_bounds.merge(body_bounds(trace[apex], trace[apex], size))
        var first := float(end) + 1.0
        var closest := {}
        for collider: Dictionary in candidates:
            if (collider.one_way and end <= apex) or not segment_bounds.intersects(collider.bounds, true): continue
            for frame in range(start, mini(end, floori(first) + 1)):
                var a := trace[frame]
                var b := trace[frame + 1]
                if not body_bounds(a, b, size).intersects(collider.bounds, true): continue
                var hit := _one_way_hit(collider, profile, a, b) if collider.one_way else _solid_hit(collider, size, a, b, 0.0)
                if hit.is_empty(): continue
                if float(frame) + hit.time < first:
                    first = frame + hit.time
                    closest = hit
                    closest.frame = frame
                    closest.surface_id = collider.surface_id
                break
        if not closest.is_empty(): return closest
    return {}

func _candidates(geometry: Dictionary, left: float, right: float) -> Array:
    var a := _column(left)
    var b := _column(right)
    if a == b: return geometry.columns.get(a, []).duplicate()
    var result := []
    var seen := {}
    for column in range(a, b + 1):
        for collider: Dictionary in geometry.columns.get(column, []):
            var key: int = collider.get("index", -1)
            if key == -1:
                result.append(collider)
            elif not seen.has(key):
                seen[key] = true
                result.append(collider)
    return result

func _solid_hit(collider: Dictionary, size: Vector2, start: Vector2, finish: Vector2, inset: float) -> Dictionary:
    var travel := finish - start
    var first := -INF
    var last := 1.0
    var normal := Vector2.ZERO
    var axes: PackedVector2Array = collider.axes
    var occupied: PackedVector2Array = collider.occupied
    for i in axes.size():
        var axis := axes[i]
        var x_extent := (size.x * 0.5 - inset) * absf(axis.x)
        var y_top := (inset - size.y) * axis.y
        var y_bottom := -inset * axis.y
        var lower := occupied[i].x - x_extent - maxf(y_top, y_bottom)
        var upper := occupied[i].y + x_extent - minf(y_top, y_bottom)
        var value := start.dot(axis)
        var motion := travel.dot(axis)
        if absf(motion) < 0.0001:
            if value <= lower + CONTACT_EPSILON or value >= upper - CONTACT_EPSILON: return {}
            continue
        var neutral := 1.0 / motion
        var t0 := (lower - value) * neutral
        var t1 := (upper - value) * neutral
        var enter := minf(t0, t1)
        if enter > first:
            first = enter
            normal = -axis * signf(motion)
        last = minf(last, maxf(t0, t1))
        if last <= maxf(first, 0.0): return {}
    return {"time": maxf(0.0, first), "normal": normal if first >= -0.01 else Vector2.ZERO}

func _one_way_hit(collider: Dictionary, profile: Dictionary, start: Vector2, finish: Vector2) -> Dictionary:
    if finish.y <= start.y: return {}
    var half: float = profile.body_size.x * 0.5
    var first := INF
    var normal := Vector2.ZERO
    for face: Dictionary in collider.faces:
        if not _floor(face.normal, profile): continue
        var below := _face_y(face, finish.x, half, 1.0)
        if not is_finite(below) or finish.y < below: continue
        var above := _face_y(face, start.x, half, 1.0)
        if not is_finite(above) or start.y > above + CONTACT_EPSILON: continue
        var ratio := maxf(0.0, above - start.y) / maxf(0.001, finish.y - start.y + above - below)
        if ratio < first:
            first = ratio
            normal = face.normal
    if not is_finite(first): return {}
    return {"time": first, "normal": normal}

func _face_y(face: Dictionary, x: float, half: float, overlap: float) -> float:
    var from := maxf(x - half, face.a.x)
    var to := minf(x + half, face.b.x)
    if to - from < overlap: return INF
    var contact := from if face.a.y <= face.b.y else to
    return lerpf(face.a.y, face.b.y, (contact - face.a.x) / (face.b.x - face.a.x))

func _floor(normal: Vector2, profile: Dictionary) -> bool:
    return normal.y <= -cos(float(profile.floor_max_angle)) + 0.0001

func _column(x: float) -> int:
    return floori(x / COLUMN)
