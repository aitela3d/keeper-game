shader_type canvas_item;
// Вид через оптическую трубку: тёмный край с мягкой границей и тонкие нити.
uniform float shut = 0.0;
uniform float aspect = 1.6;
void fragment() {
	vec2 p = (UV - 0.5) * vec2(aspect, 1.0);
	float r = length(p);
	float open = mix(1.25, 0.455, shut);
	float edge = smoothstep(open - 0.035, open + 0.004, r);
	float shade = smoothstep(open - 0.20, open, r) * 0.45;
	float px = fwidth(p.y);
	vec2 q = abs(p);
	float gap = 0.022;
	float hair = max((1.0 - smoothstep(px * 0.5, px * 1.4, q.y)) * step(gap, q.x), (1.0 - smoothstep(px * 0.5, px * 1.4, q.x)) * step(gap, q.y));
	float post = max((1.0 - smoothstep(0.0022, 0.0022 + px, q.y)) * step(0.16, q.x), (1.0 - smoothstep(0.0022, 0.0022 + px, q.x)) * step(0.16, q.y));
	float a = max(max(edge, shade), max(hair * 0.55, post * 0.8) * step(r, open));
	COLOR = vec4(vec3(0.012, 0.014, 0.016), a * smoothstep(0.0, 0.35, shut));
}
