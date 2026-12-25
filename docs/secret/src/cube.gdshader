shader_type spatial;
render_mode cull_back, specular_schlick_ggx, depth_draw_always;
// Вода, которая держит форму.
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
instance uniform float fade = 0.0;
instance uniform float wet_now = 0.0;
global uniform float wave_time;
varying vec3 rest;
varying vec3 wpos;
varying vec3 wnor;
void vertex() {
	rest = VERTEX;
	float a = 0.012 * sin(dot(VERTEX, vec3(17.0, 11.0, 9.0)) + wave_time * 2.3) + 0.009 * sin(dot(VERTEX, vec3(-9.0, 19.0, 13.0)) - wave_time * 1.7);
	VERTEX += NORMAL * a;
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnor = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
	vec3 view = normalize(CAMERA_POSITION_WORLD - wpos);
	vec3 k = abs(normalize(cross(dFdx(rest), dFdy(rest))));
	vec2 uv = k.y > 0.6 ? rest.xz : (k.x > 0.6 ? rest.zy : rest.xy);
	vec4 a = texture(noise, uv * 1.3 + vec2(wave_time * 0.03, wave_time * 0.02));
	vec4 b = texture(noise, uv * 2.9 - vec2(wave_time * 0.04, 0.0));
	vec3 nn = normalize(wnor + (vec3(a.r, a.g, b.r) - 0.5) * 0.35);
	NORMAL = normalize((VIEW_MATRIX * vec4(nn, 0.0)).xyz);
	float f = pow(1.0 - clamp(dot(nn, view), 0.0, 1.0), 3.0);
	float light = pow(1.0 - abs(a.g + b.g - 1.0), 14.0);
	ALBEDO = mix(vec3(0.012, 0.062, 0.066), vec3(0.09, 0.17, 0.17), light * 0.7);
	EMISSION = vec3(0.10, 0.22, 0.20) * light * 0.18;
	ROUGHNESS = 0.06;
	SPECULAR = 0.6;
	ALPHA = clamp(0.62 + 0.36 * f, 0.0, 1.0) * (1.0 - fade);
}
