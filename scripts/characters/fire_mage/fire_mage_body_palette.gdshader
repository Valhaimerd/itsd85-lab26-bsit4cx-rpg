shader_type canvas_item;

varying vec3 body_tint;

void vertex() {
    body_tint = COLOR.rgb;
}

void fragment() {
    ivec3 source_rgb = ivec3(round(texture(TEXTURE, UV).rgb * 255.0));
    // Match the brightest action-only hood and face shades to the approved idle.
    if (source_rgb == ivec3(231, 155, 170)) {
        COLOR.rgb = body_tint * vec3(210.0, 123.0, 140.0) / 255.0;
    } else if (source_rgb == ivec3(255, 232, 207)) {
        COLOR.rgb = body_tint * vec3(237.0, 183.0, 139.0) / 255.0;
    }
}
