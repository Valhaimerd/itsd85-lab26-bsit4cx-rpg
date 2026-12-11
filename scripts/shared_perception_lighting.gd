extends Node

var host: Node2D
var scene_root: Node
var mask_view: SubViewport
var mask_rect: ColorRect
var mask_material: ShaderMaterial
var default_material: ShaderMaterial
var converted_materials: Dictionary = {}
var mask_resolution_scale := 1.0

const LIGHT_FUNCTION := "\nuniform sampler2D shared_perception_mask : filter_linear, repeat_disable;\nvoid light() { float seen = texture(shared_perception_mask, SCREEN_UV).r; LIGHT = vec4(LIGHT_COLOR.rgb * COLOR.rgb * LIGHT_ENERGY * seen, LIGHT_COLOR.a); }\n"

func _ready() -> void:
    mask_view = SubViewport.new()
    mask_view.name = "PerceptionMaskViewport"
    mask_view.size = Vector2i(host.get_viewport().get_visible_rect().size * mask_resolution_scale)
    mask_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
    add_child(mask_view)
    mask_rect = ColorRect.new()
    mask_rect.size = mask_view.size
    mask_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var mask_shader := Shader.new()
    mask_shader.code = """shader_type canvas_item;
render_mode unshaded;
uniform sampler2D ray_distances : filter_nearest, repeat_disable;
uniform vec2 viewer; uniform vec2 area_origin; uniform vec2 area_size;
uniform float facing_dir = 1.0; uniform float cone_edge = 0.342;
uniform float forward_enabled = 1.0; uniform bool both_directions = false; uniform float view_range = 1024.0;
uniform float near_inner; uniform float near_outer;
uniform bool cinematic_reveal = false;
void fragment() {
    vec2 d = area_origin + UV * area_size - viewer;
    float dist = length(d);
    float near_view = 1.0 - smoothstep(near_inner, near_outer, dist);
    float edge = cone_edge;
    float angle = (both_directions ? abs(d.x) : d.x * facing_dir) / max(dist, 0.001);
    float forward = smoothstep(edge - 0.10, edge + 0.10, angle);
    float angle_uv = (atan(d.y, d.x) + 3.14159265) / 6.28318530;
    float unblocked = 0.0;
    for (int i = -3; i <= 3; i++) {
        float u = fract(angle_uv + float(i) / 128.0);
        float ray_length = texture(ray_distances, vec2(u, 0.5)).r * 4096.0;
        unblocked += 1.0 - smoothstep(ray_length - 32.0, ray_length + 32.0, dist);
    }
    unblocked /= 7.0;
    float in_range = 1.0 - smoothstep(view_range - 80.0, view_range, dist);
    float seen = max(near_view, forward * in_range * (both_directions ? 1.0 : forward_enabled)) * unblocked;
    COLOR = vec4(vec3(cinematic_reveal ? 1.0 : seen), 1.0);
}"""
    mask_material = ShaderMaterial.new()
    mask_material.shader = mask_shader
    mask_material.set_shader_parameter("ray_distances", host.perception_ray_texture)
    var perception_settings := preload("res://scripts/terrain_perception.gd")
    mask_material.set_shader_parameter("near_inner", perception_settings.NEAR_INNER)
    mask_material.set_shader_parameter("near_outer", perception_settings.NEAR_OUTER)
    mask_rect.material = mask_material
    mask_view.add_child(mask_rect)
    var default_shader := Shader.new()
    default_shader.code = "shader_type canvas_item;" + LIGHT_FUNCTION
    default_material = ShaderMaterial.new()
    default_material.shader = default_shader
    default_material.set_shader_parameter("shared_perception_mask", mask_view.get_texture())
    get_tree().node_added.connect(_node_added)
    if scene_root == null:
        scene_root = host
    _apply_recursive(scene_root)

func add_outside_darkening(strength: float) -> void:
    var overlay := ColorRect.new()
    overlay.name = "OutsideDarkening"
    overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
    # Draw over the world on its canvas. HUD and menus have their own CanvasLayers.
    overlay.z_as_relative = false
    overlay.z_index = 100
    var shader := Shader.new()
    shader.code = """shader_type canvas_item;
render_mode unshaded;
uniform sampler2D perception_mask : filter_linear, repeat_disable;
uniform float strength;
void fragment() {
    float seen = texture(perception_mask, SCREEN_UV).r;
    COLOR = vec4(0.0, 0.0, 0.0, (1.0 - seen) * strength);
}"""
    var material := ShaderMaterial.new()
    material.shader = shader
    material.set_shader_parameter("perception_mask", mask_view.get_texture())
    material.set_shader_parameter("strength", strength)
    overlay.material = material
    host.perception_overlay.add_child(overlay)
    overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _exit_tree() -> void:
    if get_tree().node_added.is_connected(_node_added):
        get_tree().node_added.disconnect(_node_added)

func _process(_delta: float) -> void:
    refresh_mask()

func refresh_mask() -> void:
    if not is_instance_valid(host.perception_overlay):
        return
    var size := Vector2i(host.get_viewport().get_visible_rect().size * mask_resolution_scale)
    if size.x <= 0 or size.y <= 0:
        return
    if mask_view.size != size:
        mask_view.size = size
        mask_rect.size = size
    var overlay_material := host.perception_overlay.material as ShaderMaterial
    mask_material.set_shader_parameter("cinematic_reveal", host.has_meta("stage_cinematic_subject"))
    for key in ["viewer", "area_origin", "area_size", "facing_dir", "cone_edge", "forward_enabled", "both_directions", "view_range"]:
        mask_material.set_shader_parameter(key, overlay_material.get_shader_parameter(key))

func _node_added(node: Node) -> void:
    if scene_root == null or not scene_root.is_ancestor_of(node) or is_ancestor_of(node):
        return
    var ancestor := node.get_parent()
    while ancestor != null and ancestor != scene_root:
        if ancestor is CanvasLayer or ancestor is Control:
            return
        ancestor = ancestor.get_parent()
    _apply_added_node.call_deferred(node.get_instance_id())

func _apply_added_node(id: int) -> void:
    var node := instance_from_id(id) as Node
    if is_instance_valid(node) and node.is_inside_tree():
        _apply_recursive(node)

func _apply_recursive(node: Node) -> void:
    if not is_instance_valid(node) or node is CanvasLayer or node is Control or node == self:
        return
    if node is CanvasItem:
        _apply_material(node)
    for child in node.get_children():
        _apply_recursive(child)

func _apply_material(item: CanvasItem) -> void:
    if item.use_parent_material:
        return
    var original := item.material
    if original == null:
        item.material = default_material
        return
    if original == default_material or original in converted_materials.values() or not original is ShaderMaterial:
        return
    if converted_materials.has(original):
        item.material = converted_materials[original]
        return
    var original_shader := (original as ShaderMaterial).shader
    if original_shader == null or "unshaded" in original_shader.code or "void light(" in original_shader.code:
        return
    var shader := Shader.new()
    shader.code = original_shader.code + LIGHT_FUNCTION
    var material := original.duplicate() as ShaderMaterial
    material.shader = shader
    material.set_shader_parameter("shared_perception_mask", mask_view.get_texture())
    converted_materials[original] = material
    item.material = material
