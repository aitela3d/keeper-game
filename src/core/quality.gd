class_name Quality
extends RefCounted
## Картинка: разрешение, Apple MetalFX и отдельные детали. Числа в data/quality.json.

## Что входит в готовый набор. Любая из этих настроек, тронутая руками, делает набор «Своим».
const PARTS: Array[String] = ["textures", "shadows", "water", "fog", "models", "aa", "glow", "corners"]

static var table: Dictionary = {}
static var _curves: Dictionary = {}


static func data() -> Dictionary:
	if table.is_empty():
		table = Data.read_json("res://data/quality.json")
	return table


## Строка таблицы по номеру или по имени.
static func row(list: String) -> Dictionary:
	var rows: Array = data()[list]
	var v: Variant = Settings.values[list]
	if v is String:
		for r: Dictionary in rows:
			if r["id"] == v:
				return r
		return rows[0]
	return rows[clampi(int(v), 0, rows.size() - 1)]


## Готовый набор расставляет все детали.
static func choose(preset: String) -> void:
	var s: Dictionary = data()["presets"].get(preset, {}).get("set", {})
	for key: String in s:
		Settings.values[key] = int(s[key]) if s[key] is float else s[key]
	Settings.put("quality", preset)


## Деталь поменяли руками. Если вышло ровно как в готовом наборе, показываем его имя.
static func tune(key: String, value: Variant) -> void:
	Settings.values[key] = value
	var now: String = "custom"
	for id: String in data()["presets"]:
		var s: Dictionary = data()["presets"][id]["set"]
		if not s.is_empty() and PARTS.all(func(p: String) -> bool: return str(int(s[p]) if s[p] is float else s[p]) == str(Settings.values[p])):
			now = id
	Settings.put("quality", now)


## Сколько точек рисуется на самом деле: ширина и высота.
static func inside(shown: Vector2) -> Vector2i:
	var k: float = float(row("resolution")["w"]) * float(row("metalfx")["k"]) / maxf(shown.x, 1.0)
	return Vector2i(shown * clampf(k, 0.1, 2.0))


## Чёрные полосы: кадр 16:9 посередине экрана. Точка к точке, без растягивания.
static func frame(w: Window) -> void:
	var full: Vector2i = w.size
	var tall: int = mini(full.y, roundi(full.x * 9.0 / 16.0))
	if Settings.values["aspect"] == "wide" and tall < full.y - 2:
		w.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
		w.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
		w.content_scale_size = Vector2i(full.x, tall)
	else:
		w.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
		w.content_scale_size = Vector2i.ZERO


## Кривая контраста: чёрное остаётся чёрным, белое белым, тени и свет расходятся в стороны. Опора ниже середины: сцены тёмные.
static func curve(k: float) -> Texture2D:
	if k == 1.0:
		return null
	if not _curves.has(k):
		var img: Image = Image.create_empty(512, 1, false, Image.FORMAT_RGBAH)
		var c: float = pow(0.36 / 0.64, k - 1.0)
		for i: int in 512:
			var x: float = clampf((i + 0.5) / 512.0, 0.0, 1.0)
			var a: float = pow(x, k)
			var y: float = a / (a + c * pow(1.0 - x, k))
			img.set_pixel(i, 0, Color(y, y, y))
		_curves[k] = ImageTexture.create_from_image(img)
	return _curves[k]


## with_scale: менять ли разрешение (в проверках оно задано отдельно).
static func apply(vp: Viewport, air: Atmosphere, sea: Ocean, with_scale: bool) -> void:
	if with_scale:
		if vp is Window:
			frame(vp as Window)
		var fx: Dictionary = row("metalfx")
		var shown: Vector2 = vp.get_visible_rect().size
		var k: float = clampf(float(row("resolution")["w"]) * float(fx["k"]) / maxf(shown.x, 1.0), 0.1, 2.0)
		# Почти родное разрешение увеличивать нечем и незачем.
		vp.scaling_3d_mode = (int(fx["mode"]) if k < 0.99 else 0) as Viewport.Scaling3DMode
		vp.scaling_3d_scale = k
		Engine.max_fps = int(Settings.values["fps"])
		var sync: DisplayServer.VSyncMode = DisplayServer.VSYNC_ENABLED if Settings.values["vsync"] else DisplayServer.VSYNC_DISABLED
		if DisplayServer.window_get_vsync_mode() != sync:
			DisplayServer.window_set_vsync_mode(sync)
	var aa: Dictionary = row("aa")
	vp.use_taa = aa["taa"]
	vp.screen_space_aa = int(aa["screen"]) as Viewport.ScreenSpaceAA
	var tex: Dictionary = row("textures")
	vp.anisotropic_filtering_level = int(tex["aniso"]) as Viewport.AnisotropicFiltering
	vp.texture_mipmap_bias = tex["bias"]
	vp.mesh_lod_threshold = row("models")["lod"]
	var sh: Dictionary = row("shadows")
	var soft: int = sh["soft"]
	RenderingServer.directional_shadow_atlas_set_size(int(sh["size"]), true)
	RenderingServer.directional_soft_shadow_filter_set_quality(soft as RenderingServer.ShadowQuality)
	RenderingServer.positional_soft_shadow_filter_set_quality(clampi(soft - 1, 0, 3) as RenderingServer.ShadowQuality)
	var fog: Dictionary = row("fog")
	RenderingServer.environment_set_volumetric_fog_volume_size(int(fog["grid"][0]), int(fog["grid"][1]))
	var shown_w: float = vp.get_visible_rect().size.x
	vp.get_tree().call_group("crisp", "look", float(row("sharp")["k"]), shown_w / maxf(inside(vp.get_visible_rect().size).x, 1.0))
	air.quality(fog["on"], Settings.values["corners"], Settings.values["glow"], sh["distance"])
	sea.look(row("water")["shader"])
