extends Node2D

const HIDE_TILES := 6.0
const FADE_SECONDS := 0.2
const BREATH_SECONDS := 2.6
const CHEVRON_SCALE := 1.15
const SWAY_DISTANCE := 3.0
const CHEVRON := [Vector2(-4, -7), Vector2(4, 0), Vector2(-4, 7)]

var encounter: Node
var reveal := Vector2.ZERO
var strength := Vector2.ZERO
var breath_time := 0.0

func _ready() -> void:
    z_index = 11
    var unlit := CanvasItemMaterial.new()
    unlit.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
    material = unlit
    hide()

func _process(delta: float) -> void:
    if encounter.state != encounter.State.ACTIVE or encounter.cinematic.active:
        reveal = Vector2.ZERO
        hide()
        return
    global_position = encounter.player.body.global_position + Vector2(0, -44)
    var count: int = encounter.remaining()
    var tile: float = encounter.stage.CELL
    var hide_distance_squared := pow(HIDE_TILES * tile, 2.0)
    var origin: Vector2 = encounter.player.body.global_position
    var nearest: Array[Vector2] = [Vector2.INF, Vector2.INF]
    if count > 0 and count < 10:
        for actor in encounter.undefeated.values():
            if not is_instance_valid(actor) or not actor.alive or actor.appearance_locked:
                continue
            var offset: Vector2 = actor.global_position - origin
            if offset.length_squared() <= hide_distance_squared:
                continue
            var side: float = encounter.player.facing if is_zero_approx(offset.x) else signf(offset.x)
            var index := 0 if side < 0 else 1
            if offset.length_squared() < nearest[index].length_squared():
                nearest[index] = offset

    for index in range(2):
        var offset := nearest[index]
        var found := offset.is_finite()
        if found:
            strength[index] = lerpf(0.72, 0.32, smoothstep(HIDE_TILES, 18.0, offset.length() / tile))
        reveal[index] = move_toward(reveal[index], float(found), delta / FADE_SECONDS)
    visible = reveal != Vector2.ZERO
    breath_time = fposmod(breath_time + delta, BREATH_SECONDS)
    if visible: queue_redraw()

func _draw() -> void:
    var phase := TAU * breath_time / BREATH_SECONDS
    var pulse := 0.91 + 0.09 * cos(phase)
    var spacing := 68.0 + SWAY_DISTANCE * sin(phase)
    for index in range(2):
        if reveal[index] <= 0.0: continue
        var side := -1.0 if index == 0 else 1.0
        var center := Vector2(side * spacing, 0)
        var path := PackedVector2Array()
        for vertex in CHEVRON:
            path.append(center + Vector2(vertex.x * side, vertex.y) * CHEVRON_SCALE)
        var alpha := strength[index] * reveal[index] * pulse
        draw_polyline(path, Color(0.13, 0.08, 0.04, alpha), 4.0 * CHEVRON_SCALE, true)
        draw_polyline(path, Color(1.0, 0.77, 0.44, alpha), 2.0 * CHEVRON_SCALE, true)
