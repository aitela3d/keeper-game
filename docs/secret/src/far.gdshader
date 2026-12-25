shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled;
// Силуэт за туманом: чем он гуще, тем ближе к цвету горизонта.
global uniform vec3 sky_fog;
global uniform vec3 sky_mid;
uniform float clear = 0.0;
varying float up;
void vertex() { up = VERTEX.y; }
void fragment() {
	vec3 dark = sky_mid * 0.10 + vec3(0.0012, 0.0014, 0.0018);
	float low = smoothstep(-2.0, 14.0, up);
	ALBEDO = mix(sky_fog, dark, clear * (0.35 + 0.65 * low));
}
