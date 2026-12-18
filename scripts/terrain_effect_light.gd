extends PointLight2D

const PERCEPTION := preload("res://scripts/terrain_perception.gd")
var qa: Node2D
const BASE_ENERGY := 0.24
var base_energy := BASE_ENERGY
var flash_duration := 0.0
var flash_peak := 1.0
var flash_elapsed := 0.0
var source: WeakRef
var ending := false
var fade_in := 0.0
var fade_out := 1.0
var visibility := 0.0
var pulse_depth := 0.0
var pulse_elapsed := 0.0
var projectile_observer: WeakRef
var world_observer: WeakRef
var attached_body: WeakRef

func _ready() -> void:
    process_physics_priority = 110

func _physics_process(delta: float) -> void:
    if not is_instance_valid(qa) or not is_instance_valid(qa.body):
        queue_free()
        return
    var effect = source.get_ref() if source != null else null
    if is_instance_valid(effect) and not effect.is_queued_for_deletion() and effect.is_inside_tree():
        global_position = effect.global_position + Vector2(effect.get_meta("terrain_light_offset", Vector2.ZERO))
        if effect.has_meta("projectile_visibility_observer"):
            projectile_observer = effect.get_meta("projectile_visibility_observer")
        if effect.has_meta("lan_perception_body"):
            attached_body = effect.get_meta("lan_perception_body")
    else:
        ending = true
    fade_in = minf(1.0, fade_in + delta / 0.15)
    if ending:
        fade_out = maxf(0.0, fade_out - delta / 0.3)
        if fade_out <= 0.0:
            queue_free()
            return
    var prior_visibility := visibility
    visibility = 1.0
    if projectile_observer:
        var observer = projectile_observer.get_ref()
        if not is_instance_valid(observer):
            visibility = 0.0
        elif is_instance_valid(effect):
            visibility = observer.opacity_for(effect)
        else:
            visibility = PERCEPTION.fade_opacity(prior_visibility, observer.sees(global_position, true), delta)
    elif world_observer:
        var observer = world_observer.get_ref()
        visibility = float(is_instance_valid(observer) and observer.sees(global_position, true))
    if attached_body:
        var body := attached_body.get_ref() as CanvasItem
        if not is_instance_valid(body) or body.visibility_layer == 0:
            visibility = 0.0
    if flash_duration > 0.0:
        flash_elapsed += delta
        var flash_strength := flash_peak * (1.0 - clampf(flash_elapsed / flash_duration, 0.0, 1.0))
        energy = flash_strength * visibility * fade_out
    else:
        pulse_elapsed += delta
        var pulse := 1.0 + pulse_depth * sin(pulse_elapsed * 4.0)
        energy = base_energy * fade_in * fade_out * visibility * pulse
