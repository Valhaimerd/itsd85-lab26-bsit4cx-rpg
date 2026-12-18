extends CharacterBody2D

signal direct_hit(attacker: Node)
signal entrance_finished
signal defeated
signal death_finished

func is_freeze_immune() -> bool:
    return true

func is_knockback_immune() -> bool:
    return true

const ART := "res://assets/monsters/leshen/"
const SPECS := {
    "idle": ["RENDERED_LESHEN_IDLE_YELLOW_EYE_V2.png", 8, true, 6.67],
    "walk": ["RENDERED_LESHEN_MOVE_V5.png", 8, true, 15.0],
    "charge": ["RENDERED_LESHEN_CHARGE_V3.png", 8, true, 15.0],
    "jump": ["RENDERED_LESHEN_JUMP_V3.png", 8, false, 15.0],
    "fall": ["RENDERED_LESHEN_FALL_V1.png", 8, false, 15.0],
    "claw": ["RENDERED_LESHEN_DOWNWARD_CLAW_SWIPE_V2.png", 8, false, 15.0],
    "throw": ["RENDERED_LESHEN_THORN_THROW_V2.png", 8, false, 15.0],
    "root": ["RENDERED_LESHEN_ROOT_CAST_V2_ALIGNED_V1.png", 12, false, 15.0],
    "scream_rise": ["RENDERED_LESHEN_SCREAM_RISE_V2.png", 8, false, 15.0],
    "scream_loop": ["RENDERED_LESHEN_SCREAM_LOOP_V2.png", 8, true, 15.0],
    "scream_descent": ["RENDERED_LESHEN_SCREAM_DESCENT_V4.png", 8, false, 15.0],
    "ground_scream": ["RENDERED_LESHEN_GROUNDED_SCREAM_V3.png", 8, false, 15.0],
    "death": ["RENDERED_LESHEN_DRAMATIC_DEATH_V3.png", 8, false, 15.0],
    "awaken": ["RENDERED_LESHEN_GRAND_ENTRANCE_AWAKEN_V2.png", 8, false, 15.0],
    "rise": ["RENDERED_LESHEN_GRAND_ENTRANCE_RISE_V2.png", 8, false, 15.0],
    "settle": ["RENDERED_LESHEN_GRAND_ENTRANCE_SETTLE_V2.png", 8, false, 15.0],
}
const ANIMATION_RATE := 0.8
const GRAVITY := 1800.0
const JUMP_SPEED := -sqrt(2.0 * GRAVITY * 280.0) + 15.0
const SPEED := 250.0
const SCREAM_LIFT := 128.0
const SCREAM_LIFT_SPEED := SCREAM_LIFT * 15.0 * ANIMATION_RATE / 8.0

var damage_area: Area2D
var sprite: AnimatedSprite2D
var descent_edge_filter: ShaderMaterial
var target: Node
var controlled := false
var ai_active := false
var ai_axis := 0.0
var ai_air_axis := 0.0
var ai_walk_grace := 0.0
var ai_warning := false
var ai_charge := false
var ai_jump := false
var input_armed := false
var alive := true
const MAX_HEALTH := 800.0
const CLAW_DAMAGE := 14
const THORN_PROJECTILE := preload("res://scripts/monsters/bosses/leshen/leshen_arena_projectile.gd")
const TARGETING := preload("res://scripts/monster_targeting.gd")
const THORN_DAMAGE := THORN_PROJECTILE.BASE_DAMAGE
const ROOT_DAMAGE := 20
# Native 64 x 64 frame coordinates. Trace the woody spikes and leave dirt and open air outside.
const ROOT_PEAK_HITBOX := [
    Vector2(36, 16), Vector2(35, 23), Vector2(31, 27), Vector2(37, 35),
    Vector2(38, 41), Vector2(35, 49), Vector2(40, 44), Vector2(43, 33),
    Vector2(46, 39), Vector2(44, 47), Vector2(40, 53), Vector2(46, 55),
    Vector2(18, 56), Vector2(26, 51), Vector2(24, 47), Vector2(18, 41),
    Vector2(18, 37), Vector2(21, 33), Vector2(22, 40), Vector2(31, 46),
    Vector2(33, 43), Vector2(30, 35), Vector2(26, 27), Vector2(30, 23),
]
const ROOT_HITBOXES := [
    [
        Vector2(34, 46), Vector2(36, 48), Vector2(34, 52), Vector2(40, 54),
        Vector2(22, 55), Vector2(28, 51), Vector2(33, 50),
    ],
    [
        Vector2(35, 37), Vector2(36, 40), Vector2(31, 45), Vector2(36, 53),
        Vector2(42, 48), Vector2(44, 48), Vector2(41, 54), Vector2(46, 55),
        Vector2(16, 55), Vector2(23, 51), Vector2(20, 46), Vector2(23, 46),
        Vector2(29, 53), Vector2(29, 43),
    ],
    [
        Vector2(35, 26), Vector2(36, 30), Vector2(31, 35), Vector2(37, 49),
        Vector2(41, 45), Vector2(44, 39), Vector2(46, 41), Vector2(42, 53),
        Vector2(48, 55), Vector2(15, 55), Vector2(26, 51), Vector2(19, 45),
        Vector2(20, 40), Vector2(23, 39), Vector2(24, 45), Vector2(32, 50),
        Vector2(28, 40), Vector2(27, 34),
    ],
    ROOT_PEAK_HITBOX,
    ROOT_PEAK_HITBOX,
    [
        Vector2(35, 22), Vector2(37, 25), Vector2(30, 33), Vector2(36, 40),
        Vector2(36, 49), Vector2(40, 46), Vector2(43, 39), Vector2(46, 43),
        Vector2(42, 53), Vector2(47, 55), Vector2(17, 56), Vector2(24, 51),
        Vector2(19, 45), Vector2(20, 38), Vector2(23, 38), Vector2(23, 43),
        Vector2(30, 50), Vector2(32, 47), Vector2(27, 35), Vector2(28, 30),
    ],
    [
        Vector2(33, 37), Vector2(35, 39), Vector2(31, 45), Vector2(34, 53),
        Vector2(41, 47), Vector2(44, 48), Vector2(40, 54), Vector2(45, 55),
        Vector2(16, 55), Vector2(24, 52), Vector2(20, 49), Vector2(22, 46),
        Vector2(30, 53), Vector2(27, 45), Vector2(28, 42),
    ],
    [],
]
const SCENARIOS := preload("res://scripts/stages/ancient_forest/stage1_scenarios.gd")
var max_health := MAX_HEALTH
var health := MAX_HEALTH
var lan_match: Node
var claw_damage := CLAW_DAMAGE
var thorn_damage := THORN_DAMAGE
var root_damage := ROOT_DAMAGE
var facing := -1
var action := ""
var event_done := false
var root_points: Array[Vector2] = []
var root_cast_origin := Vector2.ZERO
var warnings: Array[Node] = []
var root_eruptions: Array[AnimatedSprite2D] = []
var root_hit_players: Dictionary = {}
var scream_loop_remaining := 0.0
var scream_origin_y := 0.0
var charge_debris_timer := 0.0
var footstep_timer := 0.0
var statuses: Node
var status_paused_sprite := false
var appearance_locked := false
var defer_death_presentation := false
var stage_root_warnings := false

func configure_encounter(maximum: int, damage_increase: int) -> void:
    max_health = maximum
    health = max_health
    claw_damage = SCENARIOS.scale_boss_damage(CLAW_DAMAGE, damage_increase)
    thorn_damage = SCENARIOS.scale_boss_damage(THORN_DAMAGE, damage_increase)
    root_damage = SCENARIOS.scale_boss_damage(ROOT_DAMAGE, damage_increase)

func _ready() -> void:
    statuses = preload("res://scripts/status_controller.gd").new()
    statuses.name = "Statuses"
    statuses.immunities["freeze"] = true
    add_child(statuses)
    collision_layer = 0
    collision_mask = 1 | 32
    add_to_group("rogue_test_enemies")
    add_to_group("firewall_physics_blocked")
    var collider := CollisionShape2D.new()
    var shape := RectangleShape2D.new()
    shape.size = Vector2(84, 250)
    collider.shape = shape
    collider.position = Vector2(0, -125)
    add_child(collider)
    damage_area = Area2D.new()
    damage_area.name = "DamageArea"
    damage_area.collision_layer = 4
    damage_area.collision_mask = 0
    add_child(damage_area)
    for spec in [[Vector2(47, -221), Vector2(36, 34)], [Vector2(8, -188), Vector2(46, 38)], [Vector2(-8, -155), Vector2(52, 42)], [Vector2(-8, -67), Vector2(52, 134)]]:
        var part := CollisionShape2D.new()
        var hit_shape := RectangleShape2D.new()
        hit_shape.size = spec[1]
        part.shape = hit_shape
        part.set_meta("right_center", spec[0])
        damage_area.add_child(part)
    _update_damage_area()
    sprite = AnimatedSprite2D.new()
    var edge_shader := Shader.new()
    edge_shader.code = "shader_type canvas_item; void fragment() { if (COLOR.a < 32.0 / 255.0) { discard; } }"
    descent_edge_filter = ShaderMaterial.new()
    descent_edge_filter.shader = edge_shader
    sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    sprite.position = Vector2(0, -162)
    sprite.scale = Vector2(2, 2)
    var frames := SpriteFrames.new()
    frames.remove_animation("default")
    for key in SPECS:
        var spec: Array = SPECS[key]
        var texture: Texture2D = load(ART + spec[0])
        frames.add_animation(key)
        var motion_rate := 0.8 if key in ["walk", "ground_scream"] else (0.7 if key == "charge" else (0.9 if key == "root" else 1.0))
        frames.set_animation_speed(key, spec[3] * ANIMATION_RATE * motion_rate)
        frames.set_animation_loop(key, spec[2])
        for i in range(spec[1]):
            var atlas := AtlasTexture.new()
            atlas.atlas = texture
            atlas.region = Rect2(i * 192, 0, 192, 248)
            frames.add_frame(key, atlas)
    sprite.sprite_frames = frames
    add_child(sprite)
    sprite.flip_h = true
    sprite.animation_changed.connect(_apply_animation_registration)
    sprite.frame_changed.connect(_on_frame)
    sprite.animation_finished.connect(_on_finished)
    sprite.play("idle")

func _apply_animation_registration() -> void:
    # Scene-only registration uses one scale and anchor per sheet, never per frame.
    var registration := {
        "walk": Vector2(0.96, 205.0),
        "scream_rise": Vector2(0.95, 205.0),
        "scream_loop": Vector2(0.95, 205.0),
        "scream_descent": Vector2(0.90, 205.0),
        "jump": Vector2(0.96, 205.0),
        "fall": Vector2(0.90, 205.0),
        "awaken": Vector2(0.85, 205.0),
        "rise": Vector2(0.85, 222.0),
        "settle": Vector2(0.85, 220.0),
        "throw": Vector2(0.9, 212.0),
        "charge": Vector2(0.8075, 202.0),
        "root": Vector2(0.935, 204.0),
    }
    sprite.material = descent_edge_filter if sprite.animation == "scream_descent" else null
    var settings: Vector2 = registration.get(str(sprite.animation), Vector2(1.0, 205.0))
    sprite.scale = Vector2.ONE * (2.0 * settings.x)
    sprite.position = Vector2(0, -(settings.y - 124.0) * sprite.scale.y)
    _apply_scream_registration()
    _apply_fall_registration()
    _apply_ground_scream_registration()

func _apply_ground_scream_registration() -> void:
    if sprite.animation == "ground_scream":
        var progress := float(sprite.frame) / 7.0
        sprite.position = Vector2(22.0 * facing * progress, -162.0 - 2.0 * progress)

func _apply_fall_registration() -> void:
    if sprite.animation == "fall":
        # Keep the head closer at the handoff, then return toward the landing anchor.
        var progress := float(sprite.frame) / 7.0
        sprite.position = Vector2(lerpf(-12.0 * facing, 0.0, progress), lerpf(-168.075, -196.2, progress))

func _apply_scream_registration() -> void:
    if sprite.animation == "scream_loop":
        sprite.position += Vector2(-28.0 * facing, -30.0) * 0.95
    elif sprite.animation == "scream_descent":
        var progress := float(sprite.frame) / 7.0
        sprite.position = Vector2(lerpf(-28.0 * facing * 0.95, 0.0, progress), lerpf(-192.0 * 0.95, -180.0 * 0.90, progress))
    if sprite.animation in ["scream_rise", "scream_loop", "scream_descent"]:
        sprite.position.x -= 15.4 * facing

func _update_damage_area() -> void:
    for part in damage_area.get_children():
        if not part is CollisionShape2D or not part.has_meta("right_center"): continue
        var center: Vector2 = part.get_meta("right_center")
        part.position = Vector2(center.x * facing, center.y)

func get_damage_bounds() -> Rect2:
    var bounds := Rect2()
    for part in damage_area.get_children():
        if not part is CollisionShape2D or not part.shape is RectangleShape2D: continue
        var rectangle: Rect2 = Rect2(part.global_position - part.shape.size * 0.5, part.shape.size)
        bounds = rectangle if bounds.size == Vector2.ZERO else bounds.merge(rectangle)
    return bounds

func set_arena_controlled(value: bool) -> void:
    controlled = value
    input_armed = false
    velocity.x = 0

func _input(event: InputEvent) -> void:
    if not controlled or not input_armed or not alive or not event is InputEventKey or not event.pressed or event.echo:
        return
    if not action.is_empty(): return
    match event.physical_keycode:
        KEY_J: _start("claw")
        KEY_K: _start("throw")
        KEY_L: _start("root")
        KEY_I: _start("scream_rise")
        KEY_G: _start("ground_scream")
        KEY_B:
            appearance_locked = true
            damage_area.collision_layer = 0
            entrance_finished.connect(_end_manual_entrance, CONNECT_ONE_SHOT)
            _start("awaken")
        KEY_H: _defeat()

func _end_manual_entrance() -> void:
    appearance_locked = false
    damage_area.collision_layer = 4

func _physics_process(delta: float) -> void:
    if alive and not appearance_locked and action == "root" and not root_eruptions.is_empty():
        _hit_root_contacts()
    if alive and statuses and not statuses.can_attack():
        if sprite.is_playing():
            sprite.pause()
            status_paused_sprite = true
        velocity.x = 0.0
        if not is_on_floor(): velocity.y += GRAVITY * delta
        move_and_slide()
        return
    if status_paused_sprite:
        sprite.play()
        status_paused_sprite = false
    if controlled and not input_armed:
        input_armed = not (Input.is_action_pressed("qa_left") or Input.is_action_pressed("qa_right") or Input.is_action_pressed("qa_jump") or Input.is_key_pressed(KEY_P) or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT))
    if action in ["scream_rise", "scream_loop", "scream_descent"]:
        if action == "scream_loop":
            scream_loop_remaining -= delta
            if scream_loop_remaining <= 0.0:
                _start("scream_descent")
        velocity = Vector2.ZERO
        if action in ["scream_rise", "scream_loop"]:
            var rise_distance := minf(SCREAM_LIFT_SPEED * delta, maxf(0.0, global_position.y - (scream_origin_y - SCREAM_LIFT)))
            move_and_collide(Vector2(0, -rise_distance))
        elif action == "scream_descent":
            # Reach the takeoff height as the final pose begins, not after it finishes.
            var descent_distance := minf(SCREAM_LIFT_SPEED * (8.0 / 7.0) * delta, maxf(0.0, scream_origin_y - global_position.y))
            move_and_collide(Vector2(0, descent_distance))
        return
    if not is_on_floor(): velocity.y += GRAVITY * delta
    var axis := Input.get_axis("qa_left", "qa_right") if controlled and input_armed and alive and action.is_empty() else 0.0
    if ai_active and not controlled and alive and action.is_empty(): axis = ai_axis
    if statuses: axis *= statuses.movement_multiplier()
    if axis != 0 and not (ai_active and not controlled):
        facing = 1 if axis > 0 else -1
        sprite.flip_h = facing < 0
        _update_damage_area()
    var charging := controlled and input_armed and Input.is_key_pressed(KEY_P) and action.is_empty() and is_on_floor()
    if ai_active and not controlled and action.is_empty() and is_on_floor():
        charging = ai_charge
        ai_air_axis = axis
    velocity.x = axis * SPEED * (1.65 if charging else 1.0)
    if (controlled or ai_active) and alive and is_on_floor() and charging and axis != 0.0:
        footstep_timer -= delta
        if footstep_timer <= 0.0:
            _sound("Footstep.wav")
            footstep_timer = 0.34
    else:
        footstep_timer = 0.0
    charge_debris_timer -= delta
    if charging and axis != 0 and charge_debris_timer <= 0:
        charge_debris_timer = 0.8
        var dust := _effect("RENDERED_LESHEN_CHARGE_DEBRIS_V1.png", 8, global_position + Vector2(0, -51), false, 10.0)
        dust.scale *= 1.5
    if controlled and input_armed and alive and action.is_empty() and is_on_floor() and not statuses.has_status("root") and Input.is_action_just_pressed("qa_jump"):
        velocity.y = JUMP_SPEED
        sprite.play("jump")
    if ai_active and ai_jump and alive and action.is_empty() and is_on_floor() and not statuses.has_status("root"):
        velocity.y = JUMP_SPEED
        sprite.play("jump")
    ai_jump = false
    if ai_active and not controlled:
        if axis != 0.0:
            ai_walk_grace = 0.2
        else:
            ai_walk_grace = maxf(0.0, ai_walk_grace - delta)
    else:
        ai_walk_grace = 0.0
    var was_grounded := is_on_floor()
    move_and_slide()
    if action.is_empty():
        if not is_on_floor():
            if velocity.y >= 0 and sprite.animation != "fall" and (sprite.animation != "jump" or not sprite.is_playing()):
                sprite.play("fall")
            elif velocity.y < 0 and was_grounded: sprite.play("jump")
        elif axis != 0:
            var desired := "charge" if charging else "walk"
            if sprite.animation != desired: sprite.play(desired)
        elif ai_active and not controlled and not ai_warning and ai_walk_grace > 0.0 and sprite.animation in ["walk", "charge"]:
            pass
        elif sprite.animation != "idle": sprite.play("idle")

func _start(next: String) -> void:
    action = next
    event_done = false
    if next == "throw" and is_instance_valid(target):
        var target_dx: float = target.body.global_position.x - global_position.x
        if absf(target_dx) > 1.0:
            facing = 1 if target_dx > 0 else -1
            sprite.flip_h = facing < 0
            _update_damage_area()
    if next == "scream_rise":
        scream_origin_y = global_position.y
    sprite.play(next)
    match next:
        "root":
            root_cast_origin = global_position
            _sound("AOE Attack.wav")
        "claw":
            _sound("Claw Attack.wav")
            _start_claw_effect()
        "throw": _sound("Ranged Attack.wav")
        "ground_scream": _sound("Scream Ground.wav")
        "scream_rise": _sound("Scream.wav")
        "scream_loop":
            scream_loop_remaining = 1.5
            _emit_scream_debris()
        "awaken":
            _sound("Entrance Awaken.wav")
            _effect("RENDERED_LESHEN_ENTRANCE_LEAVES_V1.png", 8, global_position + Vector2(0, -130), false, 10.0)
        "rise": _sound("Entrance Rise.wav")
        "settle": _sound("Entrance Settle.wav")
        "death": _sound("Death.wav")

func _on_frame() -> void:
    if sprite.animation == "ground_scream":
        _apply_ground_scream_registration()
    if sprite.animation == "fall":
        _apply_fall_registration()
    if sprite.animation == "scream_descent":
        _apply_scream_registration()
    if sprite.animation == "death":
        # Correct the later drawn collapse frames' ground registration in the QA scene.
        var offsets := [0.0, 0.0, 0.0, 2.0, 30.0, 30.0, 26.0, 26.0]
        sprite.position.y = -162.0 + offsets[sprite.frame]
    if event_done: return
    if action == "claw" and sprite.frame >= 4:
        event_done = true
        for victim in contact_candidates():
            if not _claw_hits_target(victim):
                continue
            if not preload("res://scripts/stage_damage.gd").try_hit(victim, claw_damage, false):
                continue
            var knockback = victim.get_node_or_null("TrollKnockback")
            if knockback: knockback.apply_push(facing, 64.0)
            _impact_sound(victim.body.global_position)
    elif action == "throw" and sprite.frame >= 4:
        event_done = true
        var shot := THORN_PROJECTILE.new()
        var aim_target := target
        if not TARGETING.can_detect_actor(aim_target):
            aim_target = null
        shot.target = aim_target
        shot.source = self
        shot.damage = thorn_damage
        var release_point := global_position + Vector2(facing * 88, -180)
        var target_point: Vector2 = aim_target.body.global_position + Vector2(0, -45) if is_instance_valid(aim_target) else release_point + Vector2(facing, 0)
        shot.direction = (target_point - release_point).normalized()
        if shot.direction == Vector2.ZERO: shot.direction = Vector2(facing, 0)
        get_parent().add_child(shot)
        shot.global_position = release_point
    elif action == "root" and sprite.frame >= 6:
        event_done = true
        sprite.pause()
        _roots()

func _emit_scream_debris() -> void:
    var offsets := [Vector2(13, -255), Vector2(-38, -222), Vector2(54, -193), Vector2(5, -169), Vector2(-44, -139), Vector2(50, -115), Vector2(1, -90), Vector2(-39, -57), Vector2(37, -27)]
    for offset in offsets:
        if not is_inside_tree() or action not in ["scream_rise", "scream_loop"]: return
        var debris := _effect("RENDERED_LESHEN_SCREAM_DEBRIS_V2.png", 8, global_position + Vector2(offset.x * facing, offset.y), false, 10.0, true)
        debris.scale *= 0.7
        debris.set_meta("scream_debris", true)
        var fall := debris.create_tween()
        fall.tween_property(debris, "global_position:y", debris.global_position.y + 130.0, 1.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
        await get_tree().create_timer(0.08).timeout

func _start_claw_effect() -> void:
    # The strike occurs at frame 5; start its visual approximately 0.1 seconds earlier.
    var delay := maxf(0.0, 4.0 / (15.0 * ANIMATION_RATE) - 0.1)
    await get_tree().create_timer(delay).timeout
    if not is_inside_tree() or action != "claw": return
    var claw_fx := _effect("RENDERED_LESHEN_CLAW_SWIPE_V1.png", 8, global_position + Vector2(facing * 145, -75), false, 12.0)
    claw_fx.scale *= 1.5

func contact_candidates() -> Array:
    if is_instance_valid(lan_match):
        return lan_match.living_players().filter(func(actor): return actor.is_targetable())
    return [target] if is_instance_valid(target) else []

func _claw_hits_target(actor: Node = null) -> bool:
    if actor == null: actor = target
    if not is_instance_valid(actor) or not is_instance_valid(actor.collision): return false
    var center: Vector2 = actor.collision.global_position
    var half: Vector2 = actor.collision.shape.size * actor.collision.global_scale.abs() * 0.5
    var victim := PackedVector2Array([center + Vector2(-half.x, -half.y), center + Vector2(half.x, -half.y), center + Vector2(half.x, half.y), center + Vector2(-half.x, half.y)])
    var areas := [
        [Vector2(0, -154), Vector2(45, -205), Vector2(204, -107), Vector2(158, -40)],
        [Vector2(-15, -118), Vector2(60, -185), Vector2(160, -75), Vector2(55, -5)],
    ]
    for area in areas:
        var attack := PackedVector2Array()
        for point in area: attack.append(global_position + Vector2(point.x * facing, point.y))
        if not Geometry2D.intersect_polygons(attack, victim).is_empty(): return true
    return false

func _on_finished() -> void:
    match action:
        "scream_rise": _start("scream_loop")
        "scream_descent", "claw", "throw", "root", "ground_scream": action = ""
        "settle":
            action = ""
            entrance_finished.emit()
        "awaken": _start("rise")
        "rise": _start("settle")
        "death_scream":
            _start("death")
            _effect("RENDERED_LESHEN_DEATH_DEBRIS_V1.png", 8, global_position + Vector2(0, -50), false, 10.0)
        "death":
            sprite.pause()
            death_finished.emit()
    if action.is_empty() and sprite.animation not in ["jump", "fall"]: sprite.play("idle")

func _root_surface_points(origin: Vector2) -> Array[Vector2]:
    var points: Array[Vector2] = []
    var top := origin.y - 3.0 * 128.0 - 1.0
    # Physics safe margin can leave the body a fraction of a unit above the floor.
    var bottom := origin.y + 128.0 + 1.0
    # Ten evenly spaced, boss-centered positions across five tile widths.
    for i in range(10):
        var x := origin.x - 320.0 + 32.0 + i * 64.0
        var cursor := top
        for _step in range(128):
            if cursor >= bottom: break
            var query := PhysicsRayQueryParameters2D.create(Vector2(x, cursor), Vector2(x, bottom), 1)
            var hit := get_world_2d().direct_space_state.intersect_ray(query)
            if hit.is_empty(): break
            var point: Vector2 = hit.position
            if hit.normal.y < -0.5 and point.y >= top and point.y <= bottom:
                var clearance := PhysicsShapeQueryParameters2D.new()
                var footprint := RectangleShape2D.new()
                # Approximate the eruption's visible peak, above ground.
                footprint.size = Vector2(56, 62)
                clearance.shape = footprint
                clearance.transform = Transform2D(0, point + Vector2(0, -33))
                clearance.collision_mask = 1
                if get_world_2d().direct_space_state.intersect_shape(clearance, 1).is_empty():
                    points.append(point)
            cursor = maxf(cursor + 2.0, point.y + 2.0)
    return points

func _roots() -> void:
    root_points = _root_surface_points(root_cast_origin)
    warnings.clear()
    for point in root_points:
        var warning := _effect("RENDERED_LESHEN_ROOT_WARNING_V2.png", 4, point + Vector2(0, -48), true, 13.0)
        if stage_root_warnings:
            # The ground crack straddles the surface and must draw above forest terrain.
            warning.z_index = 5
            preload("res://scripts/projectile_perception.gd").register_visual(warning, self, true)
        warnings.append(warning)
    await get_tree().create_timer(0.6).timeout
    if not is_inside_tree() or action != "root": return
    for warning in warnings:
        if is_instance_valid(warning): warning.queue_free()
    root_eruptions.clear()
    root_hit_players.clear()
    for point in root_points:
        var eruption := _effect("RENDERED_LESHEN_ROOT_ERUPTION_V1.png", ROOT_HITBOXES.size(), point + Vector2(0, -36), false, 13.0)
        eruption.scale *= 0.72
        root_eruptions.append(eruption)
    await get_tree().create_timer(0.8 / (ANIMATION_RATE * 1.3)).timeout
    root_eruptions.clear()
    root_hit_players.clear()
    if is_inside_tree() and action == "root": sprite.play()

func _hit_root_contacts() -> void:
    for victim in contact_candidates():
        if not TARGETING.can_detect_actor(victim): continue
        var victim_id: int = victim.get_instance_id()
        if root_hit_players.has(victim_id): continue
        var collision: CollisionShape2D = victim.collision
        if collision.disabled or not collision.shape is RectangleShape2D: continue
        var size: Vector2 = collision.shape.size * collision.global_scale.abs()
        var target_rect := Rect2(collision.global_position - size * 0.5, size)
        for eruption in root_eruptions:
            if not is_instance_valid(eruption) or not _root_spike_intersects(eruption, target_rect): continue
            root_hit_players[victim_id] = true
            _apply_root_hit(victim)
            break

func _root_spike_intersects(eruption: AnimatedSprite2D, target_rect: Rect2) -> bool:
    var hitbox: Array = ROOT_HITBOXES[eruption.frame]
    if hitbox.is_empty(): return false
    var local_rect := Rect2(eruption.to_local(target_rect.position) + Vector2(32, 32),
        target_rect.size / eruption.global_scale.abs())
    if eruption.flip_h:
        local_rect.position.x = 64.0 - local_rect.end.x
    if not local_rect.intersects(Rect2(12, 15, 40, 43)): return false
    var target_polygon := PackedVector2Array([
        local_rect.position, Vector2(local_rect.end.x, local_rect.position.y),
        local_rect.end, Vector2(local_rect.position.x, local_rect.end.y),
    ])
    return not Geometry2D.intersect_polygons(PackedVector2Array(hitbox), target_polygon).is_empty()

func _apply_root_hit(victim: Node) -> void:
    if not preload("res://scripts/stage_damage.gd").try_hit(victim, root_damage, false):
        return
    var status = victim.get_node_or_null("MossRoot")
    if status and victim.mode == "alive": status.apply_root(2.0)
    _impact_sound(victim.body.global_position)

func _effect(file: String, count: int, at: Vector2, hold: bool, fps: float, fade := false) -> AnimatedSprite2D:
    var fx := AnimatedSprite2D.new()
    fx.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    var frames := SpriteFrames.new()
    frames.set_animation_loop("default", false)
    frames.set_animation_speed("default", fps * ANIMATION_RATE)
    var texture: Texture2D = load(ART + file)
    for i in range(count):
        var atlas := AtlasTexture.new()
        atlas.atlas = texture
        atlas.region = Rect2(i * 64, 0, 64, 64)
        frames.add_frame("default", atlas)
    fx.sprite_frames = frames
    fx.scale = Vector2(2, 2)
    fx.flip_h = facing < 0
    add_child(fx)
    fx.top_level = true
    fx.global_position = at
    if fade:
        fx.animation_finished.connect(func():
            var tween := fx.create_tween()
            tween.tween_property(fx, "modulate:a", 0.0, 0.4)
            tween.finished.connect(fx.queue_free))
    elif not hold:
        fx.animation_finished.connect(fx.queue_free)
    fx.play()
    return fx

func _sound(file: String) -> void:
    var audio := AudioStreamPlayer2D.new()
    audio.stream = load("res://assets/audio/leshen/" + file)
    if file == "Scream.wav":
        audio.volume_db = linear_to_db(1.7)
    elif file == "Footstep.wav":
        audio.volume_db = linear_to_db(2.0)
    add_child(audio)
    audio.finished.connect(audio.queue_free)
    audio.play()

func _impact_sound(at: Vector2) -> void:
    var audio := AudioStreamPlayer2D.new()
    audio.stream = load("res://assets/audio/leshen/impact_pcm.wav")
    add_child(audio)
    audio.top_level = true
    audio.global_position = at
    audio.finished.connect(audio.queue_free)
    audio.play()

func receive_damage_from(attacker: Node, amount: float) -> bool:
    var accepted := _apply_damage(amount)
    if accepted and amount > 0.0 and alive: direct_hit.emit(attacker)
    return accepted

func receive_test_hit(amount: float) -> bool:
    return _apply_damage(amount)

func apply_poison(duration: float) -> void:
    if alive and not appearance_locked and statuses.apply_status("poison", duration):
        preload("res://scripts/monster_received_poison.gd").apply_to(self, duration)

func apply_root(duration: float) -> void:
    if alive and not appearance_locked: statuses.apply_status("root", duration)

func apply_stun(duration: float) -> void:
    if alive and not appearance_locked: statuses.apply_status("stun", duration)

func apply_slow(duration: float, strength := 0.5) -> void:
    if alive and not appearance_locked: statuses.apply_status("slow", duration, null, strength)

func apply_freeze(duration: float) -> void:
    if alive and not appearance_locked: statuses.apply_status("freeze", duration)

func _apply_damage(amount: float) -> bool:
    if appearance_locked or not alive or amount <= 0.0: return false
    health = maxf(0.0, health - amount)
    preload("res://scripts/damage_flash.gd").flash(sprite)
    if health <= 0: _defeat()
    return true

func receive_ongoing_test_damage(amount: float) -> void:
    _apply_damage(amount)

func _defeat() -> void:
    if not alive: return
    alive = false
    if is_instance_valid(damage_area): damage_area.collision_layer = 0
    for warning in warnings:
        if is_instance_valid(warning): warning.queue_free()
    if defer_death_presentation:
        action = "death_pending"
        sprite.pause()
    else:
        start_death_presentation()
    defeated.emit()

func start_death_presentation() -> void:
    action = "death_scream"
    _sound("Scream Ground.wav")
    sprite.play("ground_scream")
