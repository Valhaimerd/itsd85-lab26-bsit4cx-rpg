extends "res://scripts/monster_wolf_ai.gd"

const BOAR_SCALE := 2.0 * 46.0 / 63.0
var charge_hits: Dictionary = {}
var charge_blocked := false

func _ready() -> void:
    super._ready()
    health = FOREST_CATALOG.VITALS.boar.x
    move_speed = FOREST_CATALOG.VITALS.boar.y
    jump_speed = move_speed
    var collision: CollisionShape2D
    for child in get_children():
        if child is CollisionShape2D:
            collision = child
            break
    var shape := RectangleShape2D.new()
    shape.size = Vector2(80, 56)
    collision.shape = shape
    collision.position = Vector2(0, -28)
    var hurt := get_node("WolfHurtbox").get_child(0) as CollisionShape2D
    hurt.shape = shape
    hurt.position = collision.position
    idle_audio.cue = "1_idle"
    _animation("idle")

func _animation(action: String) -> void:
    if sprite.animation != action or not sprite.is_playing(): sprite.play(action)
    sprite.speed_scale = 0.8 if action == "attack" else 1.0
    var factor := 0.82 if action == "move" else (0.94 if action == "attack" else (0.81 if action == "death" else 1.0))
    var y := 394.4 if action == "move" else (392.3 if action == "attack" else (387.5 if action == "death" else 385.0))
    sprite.scale = Vector2.ONE * BOAR_SCALE * factor
    sprite.position.y = (y - 428.0) * BOAR_SCALE

func _physics_process(delta: float) -> void:
    if state != "dead" and _status_blocked(delta): return
    if state == "dead":
        velocity.x = 0.0
        velocity.y += 1400.0 * delta
        _status_move_and_slide()
        return
    var visible := _update_perception(delta)
    cooldown = maxf(0.0, cooldown - delta)
    jump_retry = maxf(0.0, minf(jump_retry, 1.0) - delta)
    velocity.y += 1400.0 * delta
    if is_instance_valid(drop_body) and global_position.y - 56.0 > drop_body.global_position.y + 6.0:
        remove_collision_exception_with(drop_body)
        drop_body = null
    var diff: Vector2 = target.body.global_position - global_position if visible else Vector2.ZERO
    if state == "warning":
        elapsed += delta
        velocity.x = 0.0
        _update_warning_pulse()
        _status_move_and_slide()
        if elapsed >= WARNING_DURATION:
            _end_warning()
            state = "attack"
            elapsed = 0.0
            charge_hits.clear()
            charge_blocked = false
            # The charge can bypass route waypoints while the destination stays the same.
            if _has_generated_navigation(): navigator.cancel_route()
            _animation("attack")
            _dust()
            audio.play_cue("1_attack", self)
        return
    if state == "attack":
        var previous := elapsed
        elapsed += delta
        var active_time := maxf(0.0, minf(elapsed, 1.0) - maxf(previous, 0.5))
        velocity.x = 0.0
        if active_time > 0.0 and not charge_blocked:
            var old_pos := global_position
            var distance := 640.0 * active_time
            var probe := PhysicsRayQueryParameters2D.create(global_position + Vector2(facing * 40.0, -15), global_position + Vector2(facing * (40.0 + distance + 4.0), -15), 1)
            var obstruction := get_world_2d().direct_space_state.intersect_ray(probe)
            if not obstruction.is_empty():
                charge_blocked = true
            else:
                velocity.x = facing * 640.0 * active_time / delta
            _status_move_and_slide()
            _charge_hits(old_pos, global_position)
            if is_on_wall(): charge_blocked = true
        else:
            _status_move_and_slide()
        if elapsed >= 1.5:
            state = "idle"
            cooldown = 3.0
            idle_audio.attack_finished()
        return
    if _navigation_air(delta):
        return
    if not is_on_floor():
        if jump_direction != 0.0: velocity.x = jump_direction * jump_speed
        _animation("move")
        _status_move_and_slide()
        return
    jump_direction = 0.0
    var goal: Vector2 = target.body.global_position if visible else (last_seen if has_last_seen else roam_destination)
    var generated := _has_generated_navigation()
    if not generated and (visible or has_last_seen or roaming) and _traverse_one_way(goal): _status_move_and_slide(); return
    if not generated and (visible or has_last_seen or roaming) and _fire_wall_ahead(goal): _status_move_and_slide(); return
    if not generated and (visible or has_last_seen) and _jump_obstacle(goal): _status_move_and_slide(); return
    if visible and absf(diff.x)>0.01:
        facing=signf(diff.x)
        sprite.flip_h=facing<0
    if visible and _trigger_overlaps(target.collision.global_position, facing, -32.0, 288.0, -96.0, 0.0) and cooldown <= 0.0:
        state="warning"
        elapsed=0.0
        velocity.x=0.0
        _animation("idle")
        previous_material=sprite.material
        warning_material=ShaderMaterial.new()
        warning_material.shader=WARNING_SHADER
        sprite.material=warning_material
    elif visible and generated:
        if absf(diff.y) >= CELL * 0.65 or absf(diff.x) > CELL:
            _navigate_body(delta, goal)
        else:
            velocity.x = 0.0
            _animation("idle")
    elif visible and absf(diff.y)>=CELL*0.65 and _follow_route(delta,target.body.global_position):
        pass
    elif visible and absf(diff.x)>CELL and _ground_ahead(signf(diff.x)):
        velocity.x=signf(diff.x)*move_speed
        _animation("move")
    elif not visible and _follow_wave_pursuit(delta):
        pass
    elif not visible and has_last_seen:
        if global_position.distance_to(last_seen) <= 55.0:
            velocity.x=0.0
            _animation("idle")
            search_time-=delta
            if search_time<=0: has_last_seen=false
        elif _follow_route(delta,last_seen):
            pass
        elif not generated and absf(last_seen.x-global_position.x)>55.0 and _ground_ahead(signf(last_seen.x-global_position.x)):
            facing=signf(last_seen.x-global_position.x)
            sprite.flip_h=facing<0
            velocity.x=facing*move_speed
            _animation("move")
        else:
            velocity.x=0.0
            _animation("idle")
    elif not visible:
        _roam(delta)
    else:
        velocity.x=0.0
        _animation("idle")
    _status_move_and_slide()

func _charge_hits(from: Vector2, to: Vector2) -> void:
    var start := from + Vector2(facing * 49.0, -38.0)
    var finish := to + Vector2(facing * 49.0, -38.0)
    var sweep := Rect2(start - Vector2(22, 22), Vector2(44, 44)).merge(Rect2(finish - Vector2(22, 22), Vector2(44, 44)))
    for actor in get_tree().get_nodes_in_group("wolf_target_actors"):
        if actor.mode != "alive" or charge_hits.has(actor.get_instance_id()) or not is_instance_valid(actor.collision): continue
        var c: CollisionShape2D = actor.collision
        if not c.shape is RectangleShape2D: continue
        var size: Vector2 = c.shape.size * c.global_scale.abs()
        if not sweep.intersects(Rect2(c.global_position - size * 0.5, size)) or not _clear_line(c.global_position): continue
        charge_hits[actor.get_instance_id()] = true
        if not preload("res://scripts/stage_damage.gd").try_hit(actor, 10.0, true): continue
        actor.body.velocity.x = facing * 180.0
        audio.play_cue("1_impact", actor.body)

func _dust() -> void:
    var sheet := load("res://assets/monsters/forest_qa/effects/boar_dust.png") as Texture2D
    var frames := SpriteFrames.new()
    frames.set_animation_speed("default",10.0)
    frames.set_animation_loop("default",false)
    for i in range(8):
        var frame := AtlasTexture.new()
        frame.atlas = sheet
        frame.region = Rect2(i*64,0,64,64)
        frames.add_frame("default",frame)
    var puff := AnimatedSprite2D.new()
    puff.sprite_frames = frames
    puff.set_meta("monster_effect_owner", get_instance_id())
    get_parent().add_child(puff)
    puff.global_position = global_position + Vector2(-facing * 18.0, -27.0 * BOAR_SCALE)
    puff.scale = Vector2.ONE * BOAR_SCALE
    puff.animation_finished.connect(puff.queue_free)
    puff.play()

func _die() -> void:
    _disable_damage_hitbox()
    if state == "dead": return
    if state == "warning": _end_warning()
    state="dead"
    velocity.x=0.0
    jump_direction=0.0
    if is_instance_valid(drop_body): remove_collision_exception_with(drop_body); drop_body=null
    idle_audio.set_process(false)
    if is_instance_valid(idle_audio.idle_player): idle_audio.idle_player.stop()
    _animation("death")
    audio.play_cue("1_death",self)

# Boar's movement collider is wider than Wolf's; probe from its front edge.
func _jump_obstacle(destination: Vector2) -> bool:
    if not is_on_floor() or jump_retry > 0.0 or destination.y >= global_position.y - 40.0: return false
    var direction := signf(destination.x - global_position.x)
    if direction == 0.0 or _solid_above(): return false
    var space := get_world_2d().direct_space_state
    var low := PhysicsRayQueryParameters2D.create(global_position + Vector2(0, -20), global_position + Vector2(direction * 44.0, -20), 1)
    var hit_wall := space.intersect_ray(low)
    if hit_wall.is_empty() or hit_wall.collider.is_in_group("qa_drop_platform"): return false
    var high := PhysicsRayQueryParameters2D.create(global_position + Vector2(0, -135), global_position + Vector2(direction * 44.0, -135), 1)
    if not space.intersect_ray(high).is_empty(): return false
    facing=direction
    sprite.flip_h=facing<0
    velocity.x=direction*move_speed
    jump_direction=direction
    jump_speed=move_speed
    velocity.y=-sqrt(2.0*1400.0*140.0)
    jump_retry=1.0
    _animation("move")
    return true
