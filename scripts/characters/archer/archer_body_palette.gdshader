shader_type canvas_item;

instance uniform vec2 highlight_offsets = vec2(0.0);
varying vec3 body_tint;

void vertex() {
    body_tint = COLOR.rgb;
}

void fragment() {
    vec3 source = texture(TEXTURE, UV).rgb;
    // Match idle highlights while keeping each material's shading.
    float silver = smoothstep(0.68, 0.80, source.b) * smoothstep(0.006, 0.026, source.b - source.g);
    float warm_chroma = smoothstep(0.08, 0.17, max(source.r, source.g) - source.b);
    float warm_value = smoothstep(0.20, 0.50, max(source.r, source.g));
    float trim = 1.0 - smoothstep(0.75, 0.90, source.r);
    vec3 shift = vec3(silver * highlight_offsets.x)
        + vec3(1.0, 0.86, 0.72) * warm_chroma * warm_value * trim * highlight_offsets.y;
    COLOR.rgb = max(vec3(0.0), COLOR.rgb - shift * body_tint / 255.0);
}
