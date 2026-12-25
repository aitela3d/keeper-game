shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_disabled;
// Скачанные предметы: цвет приглушён к палитре, поверх ржавчина, соль и вода.
uniform sampler2D alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D nor : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D arm : filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform sampler2D rust_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform vec3 color = vec3(1.0);
uniform float has_arm = 1.0;
uniform float wear = 0.5;
uniform float soaked = 0.0;
instance uniform float wet_now = 0.0;
instance uniform float fade = 0.0;
#include "lamp_haze.gdshaderinc"
varying vec3 lp;
varying vec3 wp;
varying vec3 wn;

void vertex() {
	lp = VERTEX;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 a = texture(alb, UV).rgb * color;
	vec3 r = texture(arm, UV).rgb;
	float l = dot(a, vec3(0.3, 0.59, 0.11));
	a = mix(vec3(l), a, 0.62) * vec3(0.92, 0.90, 0.88);
	vec2 q = lp.xy + lp.zz * vec2(0.71, 0.37);
	vec4 n1 = texture(noise, q * 0.9);
	vec4 n2 = texture(noise, q * 3.7 + 0.3);
	float metal = has_arm > 0.5 ? r.b : 0.0;
	float m = n1.r * 0.5 + n1.g * 0.25 + n2.g * 0.25 + (1.0 - r.r) * 0.25;
	float k = smoothstep(1.0 - wear * 0.56, 1.12 - wear * 0.56, m) * mix(0.35, 0.9, smoothstep(0.1, 0.7, metal));
	vec3 rc = texture(rust_tex, q * 1.3).rgb * vec3(1.05, 1.0, 0.95);
	vec3 c = mix(a, rc, k);
	float grime = smoothstep(0.5, 0.85, n1.b * 0.5 + n2.r * 0.5) * wear;
	c *= 1.0 - 0.45 * grime;
	c = mix(c, vec3(0.42, 0.42, 0.39), smoothstep(0.66, 0.86, n2.g) * 0.30 * wear);
	float ro = has_arm > 0.5 ? r.g : 0.6;
	ro = mix(ro, 0.9, k * 0.8);
	c *= mix(1.0, 0.58, wet_now);
	ro = mix(ro, ro * 0.35, wet_now);
	ALBEDO = c;
	ROUGHNESS = clamp(ro, 0.05, 1.0);
	METALLIC = metal * (1.0 - k) * 0.85;
	NORMAL_MAP = texture(nor, UV).rgb;
	EMISSION = c * lamp_haze(wp, wn);
	AO = r.r;
	AO_LIGHT_AFFECT = 0.3;
	if (fade > 0.001) {
		if (fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715)))) < fade) discard;
	}
}
