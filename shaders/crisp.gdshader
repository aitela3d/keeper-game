shader_type canvas_item;
render_mode unshaded, blend_disabled;
// Чёткость после увеличения картинки: возвращает краям камня и железа резкость, которую съедают сглаживание и MetalFX.
// Усиление ограничено соседями, поэтому светлых каёмок нет. Ровное небо и туман не трогает.
uniform sampler2D screen : hint_screen_texture, filter_linear, repeat_disable;
uniform float amount = 0.6;
uniform float reach = 1.3;      // шаг в точках экрана: во сколько раз увеличена картинка

void fragment() {
	vec2 q = SCREEN_PIXEL_SIZE * reach;
	vec3 e = textureLod(screen, SCREEN_UV, 0.0).rgb;
	vec3 b = textureLod(screen, SCREEN_UV - vec2(0.0, q.y), 0.0).rgb;
	vec3 h = textureLod(screen, SCREEN_UV + vec2(0.0, q.y), 0.0).rgb;
	vec3 d = textureLod(screen, SCREEN_UV - vec2(q.x, 0.0), 0.0).rgb;
	vec3 f = textureLod(screen, SCREEN_UV + vec2(q.x, 0.0), 0.0).rgb;
	vec3 lo = min(min(b, h), min(d, f));
	vec3 hi = max(max(b, h), max(d, f));
	vec3 k3 = max(-lo / max(4.0 * hi, vec3(1e-3)), (1.0 - hi) / min(4.0 * lo - 4.0, vec3(-1e-3)));
	float k = max(-0.1875, min(max(k3.r, max(k3.g, k3.b)), 0.0));
	// Зерно на ровном месте остаётся как было.
	vec3 span = max(hi, e) - min(lo, e);
	k *= amount * smoothstep(0.012, 0.05, max(span.r, max(span.g, span.b)));
	COLOR = vec4((k * (b + h + d + f) + e) / (4.0 * k + 1.0), 1.0);
}
