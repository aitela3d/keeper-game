extends RefCounted
## Материалы странных находок по именам слотов модели.

const MODES: Dictionary = {"x_storm": 0, "x_cloud": 1, "x_bolt": 2, "x_snow": 3, "x_mirror": 4, "x_void": 5, "x_rain": 6, "x_horizon": 7, "x_duck": 8, "x_tea": 9, "x_photo_a": 10, "x_photo_b": 11, "x_plate": 12}
const NOW: String = "minute.png"


static var _plates: ShaderMaterial


static func make(id: String) -> Material:
	if id == "x_plate" and _plates:
		return _plates
	var m: ShaderMaterial = ShaderMaterial.new()
	m.shader = load("res://docs/secret/src/%s.gdshader" % ("cube" if id == "x_water" else "odd"))
	m.set_shader_parameter("noise", load("res://assets/textures/gen/noise.png"))
	if MODES.has(id):
		m.set_shader_parameter("mode", MODES[id])
	match id:
		"x_photo_a":
			m.set_shader_parameter("pic", load("res://docs/secret/models/photo.jpg"))
		"x_plate":
			_plates = m
			words()
		"x_photo_b":
			m.set_shader_parameter("pic", _minute())
	return m


## Надпись на языке игры.
static func words() -> void:
	if _plates:
		_plates.set_shader_parameter("pic", load("res://docs/secret/models/plate%s.png" % ("_en" if T.english else "")))


## Кадр того мгновения, когда предмет впервые показался, хранится рядом с записью игры.
static func _minute() -> Texture2D:
	var path: String = SaveStore.place(NOW)
	if FileAccess.file_exists(path):
		var old: Image = Image.load_from_file(path)
		if old:
			return ImageTexture.create_from_image(old)
	if DisplayServer.get_name() == "headless":
		return load("res://docs/secret/models/photo.jpg")
	var tree: SceneTree = Engine.get_main_loop()
	var img: Image = tree.root.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	img.resize(640, int(640.0 * img.get_height() / img.get_width()), Image.INTERPOLATE_LANCZOS)
	img.generate_mipmaps()
	if not Engine.is_editor_hint() and tree.root.has_node("Main") and not OS.get_cmdline_user_args().size() > 0:
		img.save_png(path)
	return ImageTexture.create_from_image(img)
