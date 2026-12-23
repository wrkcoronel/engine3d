shader_type canvas_item;
render_mode unshaded;
uniform float health_fraction : hint_range(0.0, 1.0) = 1.0;
uniform float hit_strength : hint_range(0.0, 1.0) = 0.0;
uniform bool dead = false;
void fragment() {
    float injury = 1.0 - health_fraction;
    float critical = 1.0 - smoothstep(0.05, 0.35, health_fraction);
    float pulse = (sin(TIME * (6.0 + critical * 3.0)) + 1.0) * 0.5;
    vec2 p = abs(UV - vec2(0.5)) * 2.0;
    float border_distance = 1.0 - max(p.x, p.y);
    float width = 0.08 + injury * 0.24 + critical * 0.20;
    float border = 1.0 - smoothstep(0.0, width, border_distance);
    float edge_alpha = border * (injury * 0.58 + hit_strength * 0.6 + critical * pulse * 0.14);
    float tint = critical * (0.12 + pulse * 0.06) + hit_strength * 0.10;
    float alpha = clamp(edge_alpha + tint, 0.0, 0.85);
    if (dead) { alpha = max(alpha, 0.42); }
    COLOR = vec4(0.38, 0.008, 0.006, alpha);
}
