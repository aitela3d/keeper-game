shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
// Дождь: вытянутая капля вдоль падения. Ветер кладёт струи набок.
global uniform vec3 sky_mid;
global uniform vec3 sky_top;
#include "rainfall.gdshaderinc"
#include "lamp_haze.gdshaderinc"
varying vec3 at;

void vertex() {
	vec3 fall = normalize(vec3(gale.x, -1.0, gale.y));
	vec3 c = MODEL_MATRIX[3].xyz;
	at = c;
	bool open_air = in_open_air(c) && in_open_air(c + fall * 0.5) && in_open_air(c - fall * 0.5);
	vec3 s = normalize(cross(fall, CAMERA_POSITION_WORLD - c));
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(s, 0.0), vec4(-fall * (1.0 + 0.35 * gale.z), 0.0), vec4(cross(s, -fall), 0.0), vec4(c, 1.0));
	if (!open_air) { VERTEX = vec3(0.0); }
}

void fragment() {
	ALBEDO = sky_mid * 0.9 + sky_top * 0.4 + 0.42 * lamp_haze(at, vec3(0.0, 1.0, 0.0));
	float e = smoothstep(0.0, 0.25, UV.y) * smoothstep(1.0, 0.75, UV.y) * smoothstep(0.0, 0.4, UV.x) * smoothstep(1.0, 0.6, UV.x);
	ALPHA = e * mix(0.18, 0.34, gale.z) * smoothstep(0.7, 2.8, -VERTEX.z);
}
