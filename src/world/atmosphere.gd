class_name Atmosphere
extends Node3D
## Небо, туман, солнце и луна. Берёт время суток и погоду, выдаёт свет сцены.

var env: Environment
var sun: DirectionalLight3D
var sky_mat: ShaderMaterial
## Текущие значения после смешивания ключей и погоды.
var now: Dictionary = {}
var wetness: float = 0.35
var rain: float = 0.0
var snow: float = 0.0
## Ветер 0..1, лёд на воде 0..1, снег на железе и камне 0..1.
var gale: float = 0.0
var ice: float = 0.0
var cover: float = 0.0
## Зарница 0..1 и её сторона. Событие может добавить своё к небу и морю.
var flash: float = 0.0
## Насколько объёмный туман ложится на небо и сколько кадров он только что включён.
var _sky_fog: float = 1.0
var _fog_new: int = 0
var flash_dir: Vector3 = Vector3(0, 0.1, -1)
var storm: float = 0.0
var mood: Dictionary = {}
## Дополнительное сгущение тумана, 1 обычное.
var thick: float = 1.0
var fog_off: bool = false
var _ssao: bool = false
var _sealed: bool = false
var _far_look: bool = false
var _fog_allowed: bool = true
var glow_allowed: bool = true
var sea_state: float = 1.0

var _keys: Array
var _weather: Dictionary
var _cloud_offset: Vector2 = Vector2(0.13, 0.4)
var _mist: FogVolume
var _mist_mat: ShaderMaterial


func _init() -> void:
	var data: Dictionary = Data.read_json("res://data/atmosphere.json")
	_keys = data["keys"]
	_weather = data["weather"]


func _ready() -> void:
	sky_mat = ShaderMaterial.new()
	sky_mat.shader = load("res://shaders/sky.gdshader")
	sky_mat.set_shader_parameter("clouds", load("res://assets/textures/gen/clouds.png"))
	sky_mat.set_shader_parameter("noise", load("res://assets/textures/gen/noise.png"))
	var sky: Sky = Sky.new()
	sky.sky_material = sky_mat
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_depth_begin = 20.0
	env.fog_depth_curve = 1.35
	env.fog_sky_affect = 0.0
	env.fog_aerial_perspective = 0.0
	env.fog_light_energy = 1.0
	env.volumetric_fog_enabled = true
	env.volumetric_fog_length = 130.0
	env.volumetric_fog_detail_spread = 2.0
	env.volumetric_fog_ambient_inject = 1.0
	env.volumetric_fog_gi_inject = 0.0
	env.volumetric_fog_sky_affect = 1.0
	env.volumetric_fog_anisotropy = 0.45
	env.volumetric_fog_temporal_reprojection_enabled = true
	env.volumetric_fog_temporal_reprojection_amount = 0.88
	env.ssao_enabled = false
	env.ssao_radius = 0.8
	env.ssao_intensity = 2.2
	env.ssao_power = 1.4
	env.ssao_detail = 0.4
	env.ssao_light_affect = 0.25
	env.glow_enabled = true
	env.glow_intensity = 0.32
	env.glow_bloom = 0.0
	env.glow_hdr_threshold = 1.6
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	var we: WorldEnvironment = WorldEnvironment.new()
	we.environment = env
	add_child(we)

	sun = DirectionalLight3D.new()
	sun.shadow_enabled = true
	# Слой 3: комнаты, у них свой свет.
	sun.light_cull_mask = 3 | 8
	sun.shadow_caster_mask = SunShadow.LAYER
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 90.0
	sun.directional_shadow_split_1 = 0.16
	sun.light_angular_distance = 1.6
	sun.shadow_blur = 1.6
	sun.shadow_opacity = 0.92
	sun.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	add_child(sun)

	_mist = FogVolume.new()
	_mist.shape = RenderingServer.FOG_VOLUME_SHAPE_BOX
	_mist.size = Vector3(300.0, 16.0, 300.0)
	_mist.position.y = 6.0
	_mist_mat = ShaderMaterial.new()
	_mist_mat.shader = load("res://shaders/mist.gdshader")
	_mist_mat.set_shader_parameter("noise", load("res://assets/textures/gen/clouds.png"))
	_mist.material = _mist_mat
	add_child(_mist)


static func _greyer(c: Vector3, k: float) -> Vector3:
	var l: float = c.dot(Vector3(0.3, 0.59, 0.11))
	return c.lerp(Vector3(l * 1.02, l, l * 0.99), k)


static func _v3(a: Array) -> Vector3:
	return Vector3(a[0], a[1], a[2])


## minutes: минута суток, weather: WeatherModel.
func apply(minutes: float, weather: WeatherModel, delta: float) -> void:
	var n: int = _keys.size()
	var i: int = 0
	while i < n and float(_keys[i]["at"]) <= minutes:
		i += 1
	var a: Dictionary = _keys[(i - 1 + n) % n]
	var b: Dictionary = _keys[i % n]
	var at_a: float = a["at"]
	var at_b: float = float(b["at"]) if i < n else 60.0
	var k: float = clampf((minutes - at_a) / maxf(at_b - at_a, 0.001), 0.0, 1.0)
	k = smoothstep(0.0, 1.0, k)

	var w: Dictionary = {}
	for kind: String in weather.types():
		var share: float = weather.share(kind)
		for p: String in _weather[kind]:
			w[p] = float(w.get(p, 0.0)) + float(_weather[kind][p]) * share

	# Редкое событие плавно подменяет часть погоды: штиль, особый туман, чистое небо.
	var pull: float = float(mood.get("k", 0.0))
	if pull > 0.0:
		for p: String in mood["set"]:
			w[p] = lerpf(float(w[p]), float(mood["set"][p]), pull)
	var dim: float = w["sky"]
	var top: Vector3 = _v3(a["top"]).lerp(_v3(b["top"]), k) * dim
	var mid: Vector3 = _v3(a["mid"]).lerp(_v3(b["mid"]), k) * dim
	var fog: Vector3 = _v3(a["fog"]).lerp(_v3(b["fog"]), k) * lerpf(1.0, dim, 0.8)
	var sea: Vector3 = _v3(a["sea"]).lerp(_v3(b["sea"]), k) * lerpf(1.0, dim, 0.7)
	var glow: Vector3 = _v3(a["glow"]).lerp(_v3(b["glow"]), k) * float(w["glow"])
	# Ясное небо: верх глубже и синее, у горизонта прежняя дымка.
	var blue: float = w["blue"]
	if blue > 0.0:
		top *= Vector3(1.0, 1.0, 1.0).lerp(Vector3(0.52, 0.74, 0.98), blue)
		mid *= Vector3(1.0, 1.0, 1.0).lerp(Vector3(0.80, 0.93, 1.03), blue)
	# Дождливая ночь темнее и почти без синевы: всё внимание лучу лампы.
	var dark: float = (1.0 - smoothstep(0.008, 0.06, mid.y)) * maxf(float(w["rain"]), float(w["flash"]))
	if dark > 0.0:
		top = _gloom(top, dark)
		mid = _gloom(mid, dark)
		fog = _gloom(fog, dark)
		sea = _gloom(sea, dark * 0.7)
	# Дождливый день нейтрально-серый: иначе ржавчина и латунь на пушке синеют.
	var pale: float = (1.0 - dark) * float(w["pale"]) * 0.55
	if pale > 0.0:
		top = _greyer(top, pale)
		mid = _greyer(mid, pale)
		fog = _greyer(fog, pale)
	# В дымке верх неба сливается с туманом.
	var veil: float = clampf((float(w["density"]) - 1.0) * 0.45, 0.0, 0.6)
	top = top.lerp(fog.lerp(top, 0.35), veil)
	mid = mid.lerp(fog, veil)
	var elev: float = deg_to_rad(lerpf(a["elev"], b["elev"], k))
	var azim: float = lerp_angle(deg_to_rad(a["azim"]), deg_to_rad(b["azim"]), k)
	var to_sun: Vector3 = Vector3(sin(azim) * cos(elev), sin(elev), -cos(azim) * cos(elev))
	var light: Color = Color(str(a["light"])).lerp(Color(str(b["light"])), k)
	var energy: float = lerpf(a["energy"], b["energy"], k) * float(w["light"])
	# Даже в густом тумане ближние 60 метров видно: иначе не с чем играть.
	var density: float = minf(lerpf(a["density"], b["density"], k) * float(w["density"]) * thick, 0.046)
	var low: float = lerpf(a["low"], b["low"], k)
	var vol: float = lerpf(a["vol"], b["vol"], k) * float(w["vol"])

	sea_state = w["sea_state"]
	rain = w["rain"]
	snow = w["snow"]
	gale = w["gale"]
	ice = w["ice"]
	storm = w["flash"]
	# Снег ложится за пару минут, тает чуть дольше.
	cover = move_toward(cover, ice, delta / (130.0 if ice > cover else 170.0)) if delta > 0.0 else ice
	if flash > 0.001:
		flash *= exp(-delta * 5.0)
		fog += Vector3(0.10, 0.115, 0.14) * flash
		mid += Vector3(0.07, 0.08, 0.10) * flash
	# Намокает быстро, сохнет пару минут.
	var wet_target: float = w["wet"]
	wetness = move_toward(wetness, wet_target, delta / (12.0 if wet_target > wetness else 120.0)) if delta > 0.0 else wet_target

	RenderingServer.global_shader_parameter_set("sky_top", top)
	RenderingServer.global_shader_parameter_set("sky_mid", mid)
	RenderingServer.global_shader_parameter_set("sky_fog", fog)
	RenderingServer.global_shader_parameter_set("sky_glow", glow)
	RenderingServer.global_shader_parameter_set("sky_sun_dir", to_sun)
	RenderingServer.global_shader_parameter_set("sea_body", sea)
	RenderingServer.global_shader_parameter_set("sea_state", sea_state)
	RenderingServer.global_shader_parameter_set("fog_far", density)
	RenderingServer.global_shader_parameter_set("wetness", wetness)
	RenderingServer.global_shader_parameter_set("rain_amount", rain)
	RenderingServer.global_shader_parameter_set("snow_cover", cover)
	RenderingServer.global_shader_parameter_set("gale", Vector3(0.10 + 0.52 * gale, 0.06 + 0.30 * gale, gale))
	RenderingServer.global_shader_parameter_set("plankton", float(mood.get("plankton", 0.0)) * float(mood.get("k", 0.0)))
	var dark_sky: float = 1.0 - smoothstep(0.012, 0.05, mid.y)
	sky_mat.set_shader_parameter("stars", float(w["stars"]) * dark_sky)
	sky_mat.set_shader_parameter("flash", Vector4(flash_dir.x, flash_dir.y, flash_dir.z, flash))
	sky_mat.set_shader_parameter("aurora", float(mood.get("aurora", 0.0)) * float(mood.get("k", 0.0)) * dark_sky)
	sky_mat.set_shader_parameter("meteors", float(mood.get("meteors", 0.0)) * float(mood.get("k", 0.0)) * dark_sky)

	_cloud_offset += Vector2(0.00042, 0.00021) * delta * (0.6 + 2.4 * gale)
	sky_mat.set_shader_parameter("cloud_offset", _cloud_offset)
	sky_mat.set_shader_parameter("cloud_contrast", lerpf(a["clouds"], b["clouds"], k) * float(w["clouds"]))
	sky_mat.set_shader_parameter("disc", lerpf(a["disc"], b["disc"], k) * float(w["disc"]))
	sky_mat.set_shader_parameter("disc_color", Vector3(1.0, 0.30, 0.045) * 2.4 if energy > 0.3 else Vector3(0.55, 0.65, 0.8))

	sun.look_at_from_position(to_sun * 100.0, Vector3.ZERO, Vector3.UP)
	sun.light_color = light
	sun.light_energy = energy
	sun.light_specular = lerpf(0.22, 0.6, smoothstep(0.1, 0.5, to_sun.y)) * (1.0 if energy > 0.3 else 0.5)
	sun.visible = energy > 0.03

	env.ambient_light_energy = lerpf(a["ambient"], b["ambient"], k)
	# Вблизи воздух прозрачен, вдали туман съедает горизонт полностью.
	env.fog_density = 1.0
	env.fog_depth_end = 3.2 / density
	env.fog_light_color = _to_color(fog)
	var lit: float = maxf(light.srgb_to_linear().r * energy, 0.02)
	# Движок умножает силу света на пи, здесь это возвращается обратно.
	env.fog_sun_scatter = clampf(0.035 * glow.x / (lit * PI), 0.0, 1.0)
	# Ясным днём объёмный туман незаметен: плавно сходит на нет и не считается.
	var thick: float = maxf(smoothstep(0.13, 0.34, low), clampf(float(w["density"]) - 1.0, 0.0, 1.0))
	_switch_fog(thick > 0.01 and not fog_off and _fog_allowed, delta)
	env.volumetric_fog_density = vol * 0.06 * thick
	env.volumetric_fog_albedo = Color(0.86, 0.9, 0.94)
	_mist_mat.set_shader_parameter("amount", low * vol * 1.6 * thick)
	_mist_mat.set_shader_parameter("tint", fog)
	now = {"top": top, "mid": mid, "fog": fog, "sea": sea, "energy": energy, "glow": glow, "density": density, "sun_dir": to_sun, "light": light}


## В кадре, где движок включает или выключает объёмный туман, небо читает пустую белую текстуру.
## Поэтому сначала небо плавно отвязывается от тумана, и только потом туман переключается.
func _switch_fog(want: bool, delta: float) -> void:
	if want and not env.volumetric_fog_enabled:
		_sky_fog = 0.0
		env.volumetric_fog_enabled = true
		_fog_new = 3
	elif want and _fog_new > 0:
		_fog_new -= 1
	else:
		_sky_fog = move_toward(_sky_fog, 1.0 if want else 0.0, delta * 5.0)
		# Нулевое значение должно прожить целый кадр до выключения.
		if not want and _sky_fog <= 0.0 and env.volumetric_fog_sky_affect <= 0.0:
			env.volumetric_fog_enabled = false
	env.volumetric_fog_sky_affect = _sky_fog


static func _gloom(v: Vector3, k: float) -> Vector3:
	var g: float = v.dot(Vector3(0.25, 0.55, 0.20))
	return v.lerp(v.lerp(Vector3(g * 0.92, g, g * 1.10), 0.45) * 0.92, k)


static func _to_color(v: Vector3) -> Color:
	return Color(v.x, v.y, v.z).linear_to_srgb()


## Внутри закрытой комнаты солнце и туман не видны, считать их незачем.
func indoors(sealed: bool) -> void:
	sun.shadow_enabled = not sealed
	fog_off = sealed
	env.ssao_enabled = _ssao and not sealed and not _far_look
	_sealed = sealed


## За орудием взгляд уходит в море, тени в углах там не видны.
func far_look(on: bool) -> void:
	if on != _far_look:
		_far_look = on
		env.ssao_enabled = _ssao and not _sealed and not on


## Настройки картинки, числа в data/quality.json.
func quality(fog: bool, corners: bool, glow: bool, shadow_m: float) -> void:
	_ssao = corners
	env.ssao_enabled = _ssao and not _sealed and not _far_look
	_fog_allowed = fog
	sun.directional_shadow_max_distance = shadow_m
	glow_allowed = glow
