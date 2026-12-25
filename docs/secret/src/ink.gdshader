shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back;
// Чернила поверх листов.
uniform sampler2D ink : filter_linear_mipmap;
uniform vec3 marks = vec3(0.0);
void fragment() {
	vec3 k = texture(ink, UV).rgb * marks;
	ALBEDO = vec3(0.20, 0.022, 0.016);
	ROUGHNESS = 0.9;
	SPECULAR = 0.1;
	ALPHA = clamp(max(k.r, max(k.g, k.b)), 0.0, 1.0) * 0.94;
}
