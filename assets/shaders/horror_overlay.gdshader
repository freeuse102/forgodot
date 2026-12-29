shader_type canvas_item;

uniform float vignette_strength : hint_range(0.0, 2.0) = 0.88;
uniform float grain_strength : hint_range(0.0, 0.25) = 0.04;
uniform float danger_pulse : hint_range(0.0, 1.0) = 0.0;
uniform float damage_flash : hint_range(0.0, 1.0) = 0.0;
uniform float hide_mask : hint_range(0.0, 1.0) = 0.0;
uniform float blackout : hint_range(0.0, 1.0) = 0.0;
uniform float blink_close : hint_range(0.0, 1.0) = 0.0;
uniform float dizzy_amount : hint_range(0.0, 1.0) = 0.0;

float rand(vec2 co) {
    return fract(sin(dot(co, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
    vec2 uv = UV;
    vec2 center = uv - vec2(0.5);
    float dist = length(center * vec2(1.18, 0.96));

    float vig = smoothstep(0.28, 0.84, dist) * vignette_strength;
    float beat = 0.5 + 0.5 * sin(TIME * 7.5);
    float red_edge = smoothstep(0.24, 0.80, dist) * danger_pulse * (0.55 + 0.45 * beat);

    float g = (rand(uv * 320.0 + vec2(fract(TIME * 19.0), fract(TIME * 7.0))) - 0.5) * grain_strength;

    // Under-bed / Almari slit view mask
    float slit = 0.0;
    if (hide_mask > 0.01) {
        float edge_y = abs(uv.y - 0.5);
        float slat = step(0.18, abs(fract(uv.x * 6.0) - 0.5));
        slit = smoothstep(0.14, 0.32, edge_y) * hide_mask + slat * 0.16 * hide_mask;
    }

    // Realistic waking-up eyelid blink curve
    float lid = 0.0;
    if (blink_close > 0.005) {
        float curve = 0.5 - (center.x * center.x) * 0.55;
        float open_band = max(0.0, (1.0 - blink_close) * curve);
        lid = smoothstep(open_band - 0.04, open_band + 0.04, abs(center.y));
    }

    // Dizzy radial dark haze while fainting / waking up
    float dizzy = smoothstep(0.08, 0.65, dist) * dizzy_amount * (0.75 + 0.25 * sin(TIME * 4.5));

    vec3 col = vec3(0.0, 0.0, 0.0);
    col = mix(col, vec3(0.72, 0.03, 0.03), clamp(red_edge + damage_flash * 0.85, 0.0, 1.0));
    float alpha = clamp(
        vig * 0.72 + red_edge * 0.58 + damage_flash * 0.62 + slit * 0.94 + dizzy * 0.82 + abs(g) * 0.32,
        0.0, 0.98
    );
    alpha = max(alpha, max(blackout, lid));
    col = mix(col, vec3(0.0, 0.0, 0.0), max(blackout, lid));
    col += vec3(g * 0.28);

    COLOR = vec4(col, alpha);
}
