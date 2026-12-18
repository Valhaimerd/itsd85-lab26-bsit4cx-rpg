extends Node2D
var velocity := Vector2.ZERO
var remaining := 8.0
var owner_id := 0
var audio: Node
var speed := 460.8
var damage := 6.0
var flight_asset := "giant_spider_web_flight"
var impact_asset := "giant_spider_web_impact"
var visual_scale := 2.0 * 46.0 / 57.5
var impact_scale_multiplier := 1.0
var impact_cue := "3_impact"
var applies_web_slow := true
var evaded_ids := {}

func launch(start: Vector2, direction: Vector2, source: Node) -> void:
    global_position = start
    velocity = direction.normalized() * speed
    owner_id = source.get_instance_id()
    audio = source.audio
    set_meta("monster_effect_owner", owner_id)
    var tex := load("res://assets/monsters/forest_qa/effects/%s.png" % flight_asset) as Texture2D
    var frames := SpriteFrames.new()
    frames.set_animation_speed("default",10.0)
    for i in range(8):
        var atlas := AtlasTexture.new()
        atlas.atlas = tex
        atlas.region = Rect2(i*64,0,64,64)
        frames.add_frame("default",atlas)
    var sprite := AnimatedSprite2D.new()
    sprite.sprite_frames = frames
    sprite.rotation = velocity.angle()
    sprite.scale = Vector2.ONE * visual_scale
    preload("res://scripts/projectile_perception.gd").register_visual(sprite, self)
    add_child(sprite)
    sprite.play()
func _physics_process(delta: float) -> void:
    var dt := minf(delta, remaining)
    var next := global_position + velocity * dt
    var excluded: Array[RID] = []
    for platform in get_tree().get_nodes_in_group("qa_drop_platform"):
        if platform is CollisionObject2D: excluded.append(platform.get_rid())
    var query := PhysicsRayQueryParameters2D.create(global_position, next, 1 | 32, excluded)
    var wall := get_world_2d().direct_space_state.intersect_ray(query)
    var wall_distance := global_position.distance_to(wall.position) if not wall.is_empty() else INF
    var contacts: Array[Dictionary] = []
    var segment := next - global_position
    for actor in get_tree().get_nodes_in_group("wolf_target_actors"):
        if evaded_ids.has(actor.get_instance_id()): continue
        if actor.mode != "alive" or not is_instance_valid(actor.collision): continue
        var c: CollisionShape2D = actor.collision
        if c.disabled or not c.shape is RectangleShape2D: continue
        var size: Vector2 = c.shape.size * c.global_scale.abs()
        var rect := Rect2(c.global_position - size * 0.5, size)
        var distance := 0.0 if rect.has_point(global_position) else INF
        var corners := [rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)]
        for i in range(4):
            var contact = Geometry2D.segment_intersects_segment(global_position, next, corners[i], corners[(i+1)%4])
            if contact != null: distance = minf(distance, global_position.distance_to(contact))
        if distance < wall_distance:
            contacts.append({"actor": actor, "distance": distance})
    contacts.sort_custom(func(a, b): return a.distance < b.distance)
    for entry in contacts:
        var chosen: Node = entry.actor
        if not preload("res://scripts/stage_damage.gd").try_hit(chosen, damage, true):
            evaded_ids[chosen.get_instance_id()] = true
            continue
        global_position += segment.normalized() * entry.distance
        var slow = chosen.get_node_or_null("MonsterQASlow")
        if slow and applies_web_slow: slow.apply_slow("spider_web", 0.35, 2.0)
        _impact(chosen)
        queue_free()
        return
    if not wall.is_empty(): queue_free(); return
    global_position = next
    remaining -= delta
    if remaining <= 0: queue_free()
func _impact(actor: Node) -> void:
    var tex := load("res://assets/monsters/forest_qa/effects/%s.png" % impact_asset) as Texture2D
    var frames := SpriteFrames.new()
    frames.set_animation_speed("default",10.0)
    frames.set_animation_loop("default",false)
    for i in range(8):
        var atlas := AtlasTexture.new()
        atlas.atlas = tex
        atlas.region = Rect2(i*64,0,64,64)
        frames.add_frame("default",atlas)
    var effect := AnimatedSprite2D.new()
    effect.sprite_frames = frames
    effect.position = actor.body.to_local(global_position)
    effect.scale = Vector2.ONE * visual_scale * impact_scale_multiplier
    preload("res://scripts/projectile_perception.gd").register_visual(effect, self, true)
    actor.body.add_child(effect)
    effect.animation_finished.connect(effect.queue_free)
    effect.play()
    if is_instance_valid(audio): audio.play_cue(impact_cue, actor.body)
