extends Node2D

# One 64-native-pixel tile is displayed at the arena's 2x scale.
const GRID := 128.0
@export var pit_columns: PackedInt32Array
@export var hill_column := 11
@export var upper_platform_start := 15
@export var bridge_spans: Array[Vector3i] = []
@export var has_high_ledge_bridge := false

@onready var terrain: Node2D = $ArenaTerrain
@onready var player_spawn: Marker2D = $PlayerSpawn
@onready var monster_spawn: Marker2D = $MonsterSpawn
var platform_routes: RefCounted

func _ready() -> void:
    var crest := hill_column + 1
    var down := hill_column + 2
    for x in range(25):
        var top := 5 if x in pit_columns else (3 if x == crest or x in [18, 19, 20] else 4)
        for y in range(top, 8):
            add_block(Vector2((x + 0.5) * GRID, (y + 0.5) * GRID), Vector2.ONE * GRID)
    for y in range(4):
        add_block(Vector2(-0.5 * GRID, (y + 0.5) * GRID), Vector2.ONE * GRID)
        add_block(Vector2(25.5 * GRID, (y + 0.5) * GRID), Vector2.ONE * GRID)
    _slope(PackedVector2Array([Vector2(hill_column * GRID, 4 * GRID), Vector2((hill_column + 1) * GRID, 3 * GRID), Vector2((hill_column + 1) * GRID, 4 * GRID)]))
    _slope(PackedVector2Array([Vector2(down * GRID, 3 * GRID), Vector2(down * GRID, 4 * GRID), Vector2((down + 1) * GRID, 4 * GRID)]))
    for span in bridge_spans:
        _platform(span.x, span.y, span.z)
    _build_shared_routes()

func _build_shared_routes() -> void:
    # One route graph per layout, shared by all monsters; movement still uses physics.
    platform_routes = preload("res://scripts/platform_route_graph.gd").new()
    for x in range(25):
        var y := 512.0
        if x == hill_column or x == hill_column + 2: y = 448.0
        if x == hill_column + 1 or x in [18,19,20]: y = 384.0
        platform_routes.add_surface_point(x, Vector2((x + 0.5) * GRID, y))
    for x in range(24):
        if x in [17,20]: continue
        platform_routes.connect_transition(x, x+1, "walk", true)
    var left := upper_platform_start
    for x in range(left,18):
        var id := 100 + x
        platform_routes.add_surface_point(id, Vector2((x + 0.5) * GRID, 384))
        platform_routes.connect_transition(x,id,"jump")
        platform_routes.connect_transition(id,x,"drop")
        if x > left: platform_routes.connect_transition(id-1,id,"walk",true)
    platform_routes.connect_transition(117,18,"walk",true)
    if has_high_ledge_bridge:
        platform_routes.add_surface_point(121, Vector2(21.5 * GRID,384))
        platform_routes.connect_transition(20,121,"walk",true)
        platform_routes.connect_transition(21,121,"jump")
        platform_routes.connect_transition(121,21,"drop")
    else:
        platform_routes.connect_transition(20,21,"fall")
        platform_routes.connect_transition(21,20,"jump")
    for x in pit_columns:
        var id: int = 200 + x
        platform_routes.add_surface_point(id, Vector2((x + 0.5) * GRID,640))
        platform_routes.connect_transition(x,id,"drop")
        platform_routes.connect_transition(id,x,"jump")
        if x-1 in pit_columns: platform_routes.connect_transition(id-1,id,"walk",true)

func _platform(start: int, count: int, row: int) -> void:
    # One scene unit thick leaves room for 63-native-pixel bodies in the pit.
    add_block(Vector2((start + count * 0.5) * GRID, row * GRID + 0.5), Vector2(count * GRID, 1), true)

func add_block(center: Vector2, dimensions: Vector2, one_way := false) -> void:
    var body := StaticBody2D.new()
    body.position = center
    body.collision_layer = 1
    body.collision_mask = 0
    if one_way: body.add_to_group("qa_drop_platform")
    terrain.add_child(body)
    var shape := RectangleShape2D.new()
    shape.size = dimensions
    var collider := CollisionShape2D.new()
    collider.shape = shape
    collider.one_way_collision = one_way
    body.add_child(collider)
    var visual := Polygon2D.new()
    var visible_height := 8.0 if one_way else dimensions.y
    var visual_center_y := (visible_height - dimensions.y) * 0.5 if one_way else 0.0
    visual.position.y = visual_center_y
    visual.polygon = PackedVector2Array([Vector2(-dimensions.x,-visible_height),Vector2(dimensions.x,-visible_height),Vector2(dimensions.x,visible_height),Vector2(-dimensions.x,visible_height)])
    visual.scale = Vector2.ONE * 0.5
    visual.color = Color(0.95, 0.62, 0.32) if one_way else Color("435667")
    body.add_child(visual)
    var outline := Line2D.new()
    outline.position.y = visual_center_y
    outline.points = PackedVector2Array([Vector2(-dimensions.x,-visible_height),Vector2(dimensions.x,-visible_height),Vector2(dimensions.x,visible_height),Vector2(-dimensions.x,visible_height),Vector2(-dimensions.x,-visible_height)])
    outline.scale = Vector2.ONE * 0.5
    outline.width = 2.0
    outline.default_color = Color(0.95, 0.62, 0.32) if one_way else Color("8295a3")
    body.add_child(outline)

func _slope(points: PackedVector2Array) -> void:
    var body := StaticBody2D.new()
    body.collision_layer = 1
    body.collision_mask = 0
    terrain.add_child(body)
    var collider := CollisionPolygon2D.new()
    collider.polygon = points
    body.add_child(collider)
    var visual := Polygon2D.new()
    visual.polygon = points
    visual.color = Color("435667")
    body.add_child(visual)
