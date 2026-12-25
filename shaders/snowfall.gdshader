shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
// Хлопья: мягкие, рваные, вблизи смазаны движением.
#include "lamp_haze.gdshaderinc"
#include "rainfall.gdshaderinc"
global uniform vec3 sky_mid;
global uniform vec3 sky_top;
varying float seed;
varying vec3 at;

void vertex() {
	seed = fract(float(INSTANCE_ID) * 0.61803);
	at = MODEL_MATRIX[3].xyz;
	float s = mix(0.55, 1.5, seed * seed) * (in_open_air(at) ? 1.0 : 0.0);
	vec4 v = VIEW_MATRIX * vec4(at, 1.0);
	float a = seed * 40.0 + TIME * (seed - 0.5) * 3.0;
	mat2 r = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a)));
	v.xy += r * (VERTEX.xy * vec2(1.0, 0.72 + 0.4 * seed)) * s;
	MODELVIEW_MATRIX = mat4(vec4(1.0, 0.0, 0.0, 0.0), vec4(0.0, 1.0, 0.0, 0.0), vec4(0.0, 0.0, 1.0, 0.0), vec4(0.0, 0.0, 0.0, 1.0));
	VERTEX = v.xyz;
}

void fragment() {
	vec2 c = (UV - 0.5) * 2.0;
	float a = atan(c.y, c.x);
	float r = length(c) * (1.0 + 0.08 * sin(a * 3.0 + seed * 20.0) + 0.10 * sin(a * 5.0 + seed * 50.0));
	float d = -VERTEX.z;
	ALBEDO = sky_mid * 1.25 + sky_top * 0.45 + 0.55 * lamp_haze(at, vec3(0.0, 1.0, 0.0));
	ALPHA = smoothstep(1.0, 0.25, r) * 0.80 * smoothstep(0.35, 1.3, d) * smoothstep(17.0, 10.0, d);
}
