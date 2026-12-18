extends Control

enum Kind { HEALTH, MOVEMENT, ATTACK, COOLDOWN, MAGIC, RANGE, CAST, SHIELD, STACKS, STUN, ROOT, POISON, FIRE, FREEZE, ATTACK_SPEED, ACTION_SPEED, ARMOR, RADIUS }

const SIZE := Vector2(26, 26)
const INK := Color("eac282")
var kind: Kind
const STATUS_ART := {
    Kind.STUN: preload("res://assets/ui/status/Stun.png"),
    Kind.ROOT: preload("res://assets/ui/status/Root.png"),
    Kind.POISON: preload("res://assets/ui/status/Poison.png"),
}

static var status_masks := {}
var ink: Color
var drawing_scale: float

func _init(stat: Kind, color := INK, icon_size := 26.0) -> void:
    kind = stat
    ink = color
    drawing_scale = icon_size / SIZE.x
    custom_minimum_size = Vector2.ONE * icon_size
    mouse_filter = Control.MOUSE_FILTER_IGNORE

func _draw() -> void:
    draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * drawing_scale)
    match kind:
        Kind.HEALTH:
            draw_colored_polygon(PackedVector2Array([
                Vector2(13, 22), Vector2(4, 14), Vector2(3, 9), Vector2(6, 5),
                Vector2(10, 5), Vector2(13, 8), Vector2(16, 5), Vector2(20, 5),
                Vector2(23, 9), Vector2(22, 14),
            ]), ink)
        Kind.MOVEMENT:
            for offset in [0, 8]:
                draw_polyline(PackedVector2Array([Vector2(5 + offset, 6), Vector2(12 + offset, 13), Vector2(5 + offset, 20)]), ink, 2.5, true)
        Kind.ATTACK, Kind.ATTACK_SPEED:
            draw_colored_polygon(PackedVector2Array([
                Vector2(10, 13), Vector2(18, 5), Vector2(23, 3), Vector2(21, 9), Vector2(13, 17),
            ]), ink)
            draw_line(Vector2(7, 12), Vector2(15, 20), ink, 2.5, true)
            draw_line(Vector2(11, 16), Vector2(5, 22), ink, 2.5, true)
            if kind == Kind.ATTACK_SPEED:
                draw_line(Vector2(3, 8), Vector2(12, 8), ink, 2.0, true)
                draw_line(Vector2(6, 4), Vector2(15, 4), ink, 2.0, true)
        Kind.ACTION_SPEED:
            for offset in [0, 10]:
                draw_colored_polygon(PackedVector2Array([
                    Vector2(3 + offset, 6), Vector2(13 + offset, 13), Vector2(3 + offset, 20),
                ]), ink)
        Kind.COOLDOWN:
            draw_arc(Vector2(13, 14), 8.5, 0.0, TAU, 28, ink, 2.0, true)
            draw_polyline(PackedVector2Array([Vector2(13, 9), Vector2(13, 14), Vector2(16, 16)]), ink, 2.0, true)
            draw_line(Vector2(10, 2), Vector2(16, 2), ink, 2.0, true)
        Kind.MAGIC:
            draw_colored_polygon(PackedVector2Array([
                Vector2(11, 3), Vector2(14, 10), Vector2(21, 13), Vector2(14, 16),
                Vector2(11, 23), Vector2(8, 16), Vector2(1, 13), Vector2(8, 10),
            ]), ink)
            draw_colored_polygon(PackedVector2Array([
                Vector2(21, 2), Vector2(24, 5), Vector2(21, 8), Vector2(18, 5),
            ]), ink)
        Kind.RANGE:
            draw_polyline(PackedVector2Array([Vector2(8, 8), Vector2(3, 13), Vector2(8, 18)]), ink, 2.2, true)
            draw_line(Vector2(3, 13), Vector2(23, 13), ink, 2.2, true)
            draw_polyline(PackedVector2Array([Vector2(18, 8), Vector2(23, 13), Vector2(18, 18)]), ink, 2.2, true)
        Kind.RADIUS:
            draw_arc(Vector2(13, 13), 9.5, 0.0, TAU, 28, ink, 2.2, true)
            draw_circle(Vector2(13, 13), 2.6, ink, true, -1.0, true)
        Kind.CAST:
            draw_polyline(PackedVector2Array([Vector2(6, 4), Vector2(20, 4), Vector2(18, 8), Vector2(8, 18), Vector2(6, 22), Vector2(20, 22), Vector2(18, 18), Vector2(8, 8), Vector2(6, 4)]), ink, 2.0, true)
        Kind.SHIELD:
            draw_colored_polygon(PackedVector2Array([Vector2(13, 3), Vector2(22, 7), Vector2(21, 15), Vector2(18, 20), Vector2(13, 24), Vector2(8, 20), Vector2(5, 15), Vector2(4, 7)]), ink)
        Kind.ARMOR:
            draw_colored_polygon(PackedVector2Array([
                Vector2(7, 4), Vector2(10, 4), Vector2(11, 7), Vector2(15, 7),
                Vector2(16, 4), Vector2(19, 4), Vector2(24, 9), Vector2(21, 13),
                Vector2(19, 11), Vector2(18, 17), Vector2(20, 22), Vector2(6, 22),
                Vector2(8, 17), Vector2(7, 11), Vector2(5, 13), Vector2(2, 9),
            ]), ink)
        Kind.STACKS:
            for y in [6, 12, 18]:
                draw_rect(Rect2(5, y, 16, 3), ink)
        Kind.STUN, Kind.ROOT, Kind.POISON:
            draw_texture_rect(_status_mask(), Rect2(3, 3, 20, 20), false, ink)
        Kind.FIRE:
            draw_colored_polygon(PackedVector2Array([Vector2(13, 2), Vector2(18, 11), Vector2(21, 8), Vector2(23, 16), Vector2(20, 22), Vector2(13, 24), Vector2(6, 21), Vector2(4, 16), Vector2(7, 9), Vector2(10, 13)]), ink)
        Kind.FREEZE:
            for angle in [0.0, PI / 3.0, PI * 2.0 / 3.0]:
                var arm := Vector2.from_angle(angle) * 10.0
                draw_line(Vector2(13, 13) - arm, Vector2(13, 13) + arm, ink, 2.3, true)

func _status_mask() -> Texture2D:
    if not status_masks.has(kind):
        var image: Image = STATUS_ART[kind].get_image()
        for y in range(image.get_height()):
            for x in range(image.get_width()):
                var pixel := image.get_pixel(x, y)
                image.set_pixel(x, y, Color(1, 1, 1, pixel.a * lerpf(0.45, 1.0, pixel.get_luminance())))
        status_masks[kind] = ImageTexture.create_from_image(image)
    return status_masks[kind]
