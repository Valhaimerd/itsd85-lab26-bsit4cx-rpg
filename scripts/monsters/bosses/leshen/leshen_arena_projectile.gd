extends Node2D

const BASE_DAMAGE := 10
const CONTACT_RADIUS := 55.0

var target: Node
var source: Node
var damage := BASE_DAMAGE
var direction := Vector2.RIGHT
var age := 0.0
var evaded_ids := {}

func _ready() -> void:
    add_to_group("leshen_arena_projectiles")
    var sprite := AnimatedSprite2D.new()
    sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    var frames := SpriteFrames.new()
    frames.set_animation_speed("default", 8.0)
    var texture: Texture2D = load("res://assets/monsters/leshen/RENDERED_LESHEN_BRANCH_FLIGHT_V1.png")
    for i in range(4):
        var atlas := AtlasTexture.new()
        atlas.atlas = texture
        atlas.region = Rect2(i * 64, 0, 64, 64)
        frames.add_frame("default", atlas)
    sprite.sprite_frames = frames
    sprite.scale = Vector2(2.6, 2.6)
    sprite.flip_h = direction.x < 0
    sprite.rotation = direction.angle() if direction.x >= 0 else direction.angle() - PI
    preload("res://scripts/projectile_perception.gd").register_visual(sprite, self)
    add_child(sprite)
    sprite.play()

func _physics_process(delta: float) -> void:
    age += delta
    var next := global_position + direction * 600.0 * delta
    var query := PhysicsRayQueryParameters2D.create(global_position, next, 1)
    var excluded: Array[RID] = []
    var hit := {}
    for i in range(16):
        query.exclude = excluded
        hit = get_world_2d().direct_space_state.intersect_ray(query)
        if hit.is_empty() or not hit.collider.is_in_group("qa_drop_platform"): break
        excluded.append(hit.rid)
        hit = {}
    var wall_distance := global_position.distance_squared_to(hit.position) if not hit.is_empty() else INF
    var candidates := [target] if is_instance_valid(target) else []
    if is_instance_valid(source) and is_instance_valid(source.lan_match):
        candidates = source.contact_candidates()
    var contacts: Array[Dictionary] = []
    for candidate in candidates:
        if evaded_ids.has(candidate.get_instance_id()): continue
        var point: Vector2 = candidate.body.global_position + Vector2(0, -45)
        var nearest := Geometry2D.get_closest_point_to_segment(point, global_position, next)
        if global_position.distance_squared_to(nearest) >= wall_distance or nearest.distance_to(point) >= CONTACT_RADIUS:
            continue
        # Several centers can project onto the same endpoint. Order by first contact.
        var entry := 0.0
        if global_position.distance_to(point) > CONTACT_RADIUS:
            entry = Geometry2D.segment_intersects_circle(global_position, next, point, CONTACT_RADIUS)
            if entry < 0.0: continue
        contacts.append({"actor": candidate, "fraction": entry})
    contacts.sort_custom(func(a, b): return a.fraction < b.fraction)
    for entry in contacts:
        var victim: Node = entry.actor
        if not preload("res://scripts/stage_damage.gd").try_hit(victim, damage, false):
            evaded_ids[victim.get_instance_id()] = true
            continue
        var contact := global_position.lerp(next, entry.fraction)
        var root_status = victim.get_node_or_null("MossRoot")
        if root_status and victim.mode == "alive": root_status.apply_root(1.0)
        if is_instance_valid(source): source._impact_sound(contact)
        _impact(contact)
        queue_free()
        return
    if not hit.is_empty():
        _impact(hit.position)
        queue_free()
        return
    global_position = next
    if age > 3.0: queue_free()

func _impact(at: Vector2) -> void:
    if is_instance_valid(source):
        var impact = source._effect("RENDERED_LESHEN_BRANCH_IMPACT_V2.png", 8, at, false, 10.0, true)
        preload("res://scripts/projectile_perception.gd").register_visual(impact, self, true)
        impact.scale *= 1.3
        impact.flip_h = direction.x < 0
        impact.rotation = direction.angle() if direction.x >= 0 else direction.angle() - PI
