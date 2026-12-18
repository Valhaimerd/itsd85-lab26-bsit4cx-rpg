shader_type canvas_item;

// Highlight offsets by material: steel, horn and leather, and copper scales.
instance uniform vec3 material_offsets = vec3(0.0);
varying vec3 body_tint;

void vertex() {
    body_tint = COLOR.rgb;
}

void fragment() {
    vec3 source = texture(TEXTURE, UV).rgb * 255.0;
    float red_gap = (source.r - source.g) / max(source.r, 1.0);
    float steel = 1.0 - smoothstep(0.13, 0.23, red_gap);
    float copper = smoothstep(0.25, 0.37, red_gap);
    float highlight = smoothstep(38.0, 161.0, source.r);
    bool eye_accent = source.b < 32.0 && source.g - source.b > 6.0 && source.r - source.b > source.r * 0.60;

    vec3 steel_offset = vec3(1.0, 0.94, 0.95) * material_offsets.x;
    vec3 brown_offset = vec3(1.0, 0.78, 0.75) * material_offsets.y;
    vec3 copper_offset = vec3(1.0, 0.65, 0.58) * material_offsets.z;
    vec3 offset = mix(mix(brown_offset, copper_offset, copper), steel_offset, steel);
    if (!eye_accent) {
        COLOR.rgb = max(vec3(0.0), COLOR.rgb - offset * highlight * body_tint / 255.0);
    }
}
