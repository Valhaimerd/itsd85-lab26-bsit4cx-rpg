extends Node2D

var qa: Node
var kind := ""
var skill_slot := -1
var velocity := Vector2.ZERO
var remaining := 2.0
var charge := 0.0
var hit_ids: Dictionary = {}
var storm_area := Rect2()
var storm: Dictionary = {}
var shard_variant := 1
var ignored_platforms: Array[RID] = []

func launch(owner_qa: Node, type: String, slot: int, origin: Vector2, direction: Vector2, power: float) -> void:
    qa = owner_qa
    kind = type
    skill_slot = slot
    charge = power
    global_position = origin
    velocity = direction.normalized() * (qa.ICICLE_SPEED if type == "icicle" else lerpf(qa.LANCE_MIN_SPEED, qa.LANCE_MAX_SPEED, power))
    if kind in ["lance", "icicle"]:
        ignored_platforms.assign(qa._lance_platform_exclusions())
    var visual: AnimatedSprite2D = qa._make_effect(type + "_flight")
    add_child(visual)
    visual.rotation = velocity.angle()
    visual.play(type + "_flight")

func launch_shard(owner_qa: Node, origin: Vector2, area: Rect2, owner_storm: Dictionary, variant: int) -> void:
    qa = owner_qa
    kind = "shard"
    storm_area = area
    storm = owner_storm
    shard_variant = variant
    remaining = 4.0
    global_position = origin
    velocity = Vector2(0, 500)
    var visual: AnimatedSprite2D = qa._make_effect("blizzard_shard_" + str(variant))
    add_child(visual)
    visual.play("blizzard_shard_" + str(variant))

func _physics_process(delta: float) -> void:
    if not is_instance_valid(qa):
        queue_free()
        return
    remaining -= delta
    if remaining <= 0.0:
        queue_free()
        return
    var destination := global_position + velocity * delta
    var excluded: Array[RID] = []
    excluded.assign(ignored_platforms)
    for id in hit_ids:
        var previous := instance_from_id(id) as CollisionObject2D
        if is_instance_valid(previous):
            excluded.append(previous.get_rid())
    var start := global_position
    for i in range(16):
        var query := PhysicsRayQueryParameters2D.create(start, destination, 1 | 4, excluded)
        query.collide_with_areas = true
        query.hit_from_inside = true
        var hit := get_world_2d().direct_space_state.intersect_ray(query)
        if hit.is_empty():
            global_position = destination
            return
        var collider: Object = hit.collider
        var enemy := preload("res://scripts/projectile_enemy_target.gd").enemy_from_collider(collider)
        var overhead_platform: bool = kind == "shard" and hit.position.y < storm_area.end.y - 1.0 and preload("res://scripts/area_projectile_terrain.gd").is_overhead_platform(collider, hit.normal)
        if kind == "shard":
            if enemy:
                if storm_area.grow(0.01).has_point(hit.position):
                    if storm.get("active", false):
                        qa._blizzard_shard_hit(enemy, velocity)
                        qa._shard_sound(hit.position)
                        var enemy_impact: AnimatedSprite2D = qa._play_effect_at("blizzard_impact_" + str(shard_variant), hit.position)
                        enemy_impact.set_meta("terrain_light_offset", hit.normal * 8.0)
                    hit_ids[collider.get_instance_id()] = true
                excluded.append(collider.get_rid())
                start = hit.position + velocity.normalized() * 0.1
                continue
            if overhead_platform or hit.position.y < storm_area.position.y:
                if collider is CollisionObject2D:
                    excluded.append(collider.get_rid())
                    if overhead_platform:
                        ignored_platforms.append(collider.get_rid())
                start = hit.position + velocity.normalized() * 0.1
                continue
            var impact: AnimatedSprite2D = qa._play_effect_at("blizzard_impact_" + str(shard_variant), hit.position)
            impact.set_meta("terrain_light_offset", hit.normal * 8.0)
            qa._shard_sound(hit.position)
            queue_free()
            return
        var is_enemy: bool = enemy != null and enemy.alive
        var terminal: bool = kind != "lance" or not is_enemy or hit_ids.size() >= 2
        qa._frost_projectile_hit(skill_slot, kind, hit.position, enemy if is_enemy else collider, charge, velocity, terminal)
        if kind != "lance" or not is_enemy:
            queue_free()
            return
        hit_ids[collider.get_instance_id()] = true
        if hit_ids.size() >= 3:
            queue_free()
            return
        excluded.append(collider.get_rid())
        start = hit.position + velocity.normalized() * 0.1
    global_position = destination
