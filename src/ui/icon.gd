class_name Icon
extends RefCounted
## Значки кнопок: линии из data/icons.json, отрисованные точно в нужный размер, поэтому всегда чёткие.

const LINE: float = 1.65
## Ручка ползунка: обычная и под мышью.
const KNOBS: Dictionary = {"knob": "#d9d4c7", "knob_on": "#e8b66b"}

static var _shapes: Dictionary = {}
static var _done: Dictionary = {}


## Белый значок, цвет задаёт кнопка или надпись рядом. side: сторона в точках экрана.
static func texture(id: String, side: int) -> Texture2D:
	var key: String = "%s@%d" % [id, side]
	if not _done.has(key):
		if _shapes.is_empty():
			_shapes = JSON.parse_string(FileAccess.get_file_as_string("res://data/icons.json"))
		var img: Image = Image.new()
		if KNOBS.has(id):
			img.load_svg_from_string("<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"24\" height=\"24\"><circle cx=\"12\" cy=\"12\" r=\"10.5\" fill=\"%s\" stroke=\"#10181d\" stroke-width=\"2\"/></svg>" % KNOBS[id], side / 24.0)
		elif not _shapes.has(id) or img.load_svg_from_string(_svg(_shapes[id]), side / 24.0) != OK:
			push_error("Нет значка: %s" % id)
			img = Image.create_empty(side, side, false, Image.FORMAT_RGBA8)
		_done[key] = ImageTexture.create_from_image(img)
	return _done[key]


static func _svg(shape: String) -> String:
	var line: String = ""
	var rest: String = ""
	for part: String in shape.replace(" o", "\no").replace(" fo", "\nfo").replace(" M", "\nM").split("\n"):
		if part.begins_with("M"):
			line += part + " "
			continue
		var full: bool = part.begins_with("f")
		var c: PackedStringArray = part.trim_prefix("f").trim_prefix("o").split(",")
		rest += "<circle cx=\"%s\" cy=\"%s\" r=\"%s\"%s/>" % [c[0], c[1], c[2], " fill=\"#fff\" stroke=\"none\"" if full else ""]
	return "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"24\" height=\"24\" viewBox=\"0 0 24 24\"><g fill=\"none\" stroke=\"#fff\" stroke-width=\"%.2f\" stroke-linecap=\"round\" stroke-linejoin=\"round\"><path d=\"%s\"/>%s</g></svg>" % [LINE, line, rest]


## Значок отдельным узлом, рядом с надписью.
static func node(id: String, side: int, color: Color) -> TextureRect:
	var r: TextureRect = TextureRect.new()
	r.texture = texture(id, side)
	r.modulate = color
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r
