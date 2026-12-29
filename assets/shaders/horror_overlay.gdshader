shader_type canvas_item;

uniform float vignette_strength : hint_range(0.0, 2.0) = 0.85;
uniform float grain_strength : hint_range(0.0, 0.25) = 0.045;
uniform float danger_pulse : hint_range(0.0, 1.0) = 0.0;
uniform float damage_flash : hint_range(0.0, 1.0) = 0.0;
uniform float hide_mask : hint_range(0.0, 1.0) = 0.0;

float rand(vec2 co) {
    return fract(sin(dot(co, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
    vec2 uv = UV;
    vec2 center = uv - vec2(0.5);
    float dist = length(center * vec2(1.15, 0.95));

    float vig = smoothstep(0.30, 0.86, dist) * vignette_strength;
    float beat = 0.5 + 0.5 * sin(TIME * 7.5);
    float red_edge = smoothstep(0.28, 0.82, dist) * danger_pulse * (0.55 + 0.45 * beat);

    // Subtle film grain for realistic horror atmosphere
    float g = (rand(uv * 320.0 + vec2(fract(TIME * 19.0), fract(TIME * 7.0))) - 0.5) * grain_strength;

    // Under-bed / Almari slit view mask
    float slit = 0.0;
    if (hide_mask > 0.01) {
        float edge_y = abs(uv.y - 0.5);
        float slat = step(0.18, abs(fract(uv.x * 6.0) - 0.5));
        slit = smoothstep(0.16, 0.34, edge_y) * hide_mask + slat * 0.14 * hide_mask;
    }

    vec3 col = vec3(0.0, 0.0, 0.0);
    col = mix(col, vec3(0.65, 0.04, 0.04), clamp(red_edge + damage_flash * 0.8, 0.0, 1.0));
    float alpha = clamp(vig * 0.72 + red_edge * 0.55 + damage_flash * 0.5 + slit * 0.92 + abs(g) * 0.35, 0.0, 0.96);
    col += vec3(g * 0.35);

    COLOR = vec4(col, alpha);
}
