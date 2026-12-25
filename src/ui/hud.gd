class_name Hud
extends Control
## На экране минимум: точка прицела, короткая подсказка, всплывающая добыча.

var aiming: bool = false
var in_reach: bool = false
## 0 обычный взгляд, 1 полное приближение.
var zoom: float = 0.0
## Прицел винтовки: насколько сомкнулся край трубки. Патроны: -1 не показывать.
var scope: float = 0.0
var rounds: int = -1
var rounds_all: int = 5
var heavy: int = 0
var gauge: FishFight = null
var _tube: ColorRect
var _gauge_a: float = 0.0
var _ammo_a: float = 0.0
var _ammo_was: int = -1
var _last: Array = [0.3, 0.3, 0.7, 1.0, false]
var _dot: float = 0.0
var _reach: float = 0.0
var _prompt: Label
var _name: Label
var _info: Label
var _mark: Label
var _shade: ColorRect
var _title: Label
var _note: Label
var _card: float = 0.0
var _card_to: float = 0.0
var _text: String = ""
var _prompt_a: float = 0.0
var _hint_left: float = 0.0
var _hint: String = ""
var _news: Array[PackedStringArray] = []
var _news_t: float = 0.0
var _news_a: Label
var _news_b: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shade = ColorRect.new()
	_shade.color = Color(0.02, 0.03, 0.035, 0.0)
	_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shade.visible = false
	add_child(_shade)
	_tube = ColorRect.new()
	_tube.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_tube.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tm: ShaderMaterial = ShaderMaterial.new()
	tm.shader = load("res://shaders/scope.gdshader")
	_tube.material = tm
	_tube.visible = false
	add_child(_tube)
	_title = Style.label(64, Style.PALE, true)
	_title.text = "Смотритель"
	_title.visible = false
	add_child(_title)
	_note = Style.label(20, Style.PALE)
	_note.text = "Первый запуск длится дольше обычного"
	_note.visible = false
	add_child(_note)
	_prompt = Style.label(22, Style.PALE)
	_name = Style.label(40, Style.PALE, true)
	_info = Style.label(23, Style.PALE)
	_mark = Style.label(21, Style.WARM)
	_news_a = Style.label(28, Style.WARM, true)
	_news_b = Style.label(21, Style.PALE)
	for l: Label in [_prompt, _name, _info, _mark, _news_a, _news_b]:
		add_child(l)
		l.modulate.a = 0.0
	resized.connect(_layout)
	Settings.changed.connect(_layout)
	_layout()


func _layout() -> void:
	var h: float = size.y
	for row: Array in [[_title, 64.0, 0.44], [_note, 20.0, 0.56], [_prompt, 22.0, 0.80], [_name, 40.0, 0.665], [_info, 23.0, 0.718], [_mark, 21.0, 0.625], [_news_a, 28.0, 0.075], [_news_b, 21.0, 0.118]]:
		var l: Label = row[0]
		var fs: int = Style.px(self, row[1])
		l.add_theme_font_size_override("font_size", fs)
		l.position = Vector2(0, h * float(row[2]))
		l.size = Vector2(size.x, fs * 1.6)


## Подсказка у предмета. Пустая строка убирает её.
func prompt(text: String) -> void:
	_text = text


## Одноразовая подсказка на несколько секунд.
func hint(text: String, seconds: float) -> void:
	_hint = text
	_hint_left = seconds


## Новость сверху: ранг, достижение. Новости ждут своей очереди.
func news(title_text: String, note: String) -> void:
	_news.append(PackedStringArray([title_text, note]))


func show_catch(title: String, info: String, mark: String) -> void:
	_name.text = title
	_info.text = info
	_mark.text = mark
	_card_to = 1.0


func hide_catch() -> void:
	_card_to = 0.0


## Буквы рисуются системой при первом появлении, и карточка первого улова стоила двух пропущенных кадров.
## Под заставкой весь алфавит рисуется заранее, всеми размерами, какие бывают в игре.
func letters(on: bool) -> void:
	if not on:
		for l: Node in get_tree().get_nodes_in_group("letters"):
			l.queue_free()
		return
	for src: Label in [_prompt, _name, _info, _mark, _news_a, _news_b]:
		var l: Label = src.duplicate()
		l.text = "АБВГДЕЁЖЗИЙКЛМНОПРСТУФХЦЧШЩЪЫЬЭЮЯ абвгдеёжзийклмнопрстуфхцчшщъыьэюя ABCDEFGHIJKLMNOPQRSTUVWXYZ abcdefghijklmnopqrstuvwxyz 0123456789 .,:;!?«»“”’()+-–—×%/"
		l.autowrap_mode = TextServer.AUTOWRAP_WORD
		l.modulate.a = 0.0
		l.add_to_group("letters")
		add_child(l)


func title(on: bool, long: bool = false) -> void:
	_title.visible = on
	_note.visible = on and long
	_title.modulate.a = 1.0


func shade(a: float) -> void:
	_shade.color.a = a
	# Невидимая плёнка на весь экран всё равно стоит видеокарте времени.
	_shade.visible = a > 0.002


func _process(delta: float) -> void:
	# Под верстаком, журналом и меню время подсказок стоит: новости дождутся своей очереди.
	if not is_visible_in_tree():
		return
	_dot = move_toward(_dot, 1.0 if aiming else 0.0, delta * 4.0)
	_reach = move_toward(_reach, 1.0 if in_reach else 0.0, delta * 6.0)
	_card = move_toward(_card, _card_to, delta * 3.2)
	for l: Label in [_name, _info, _mark]:
		l.modulate.a = _card
	if _news_t <= 0.0 and not _news.is_empty():
		var n: PackedStringArray = _news.pop_front()
		_news_a.text = n[0]
		_news_b.text = n[1]
		_news_t = 5.0
	_news_t = maxf(_news_t - delta, 0.0)
	for l: Label in [_news_a, _news_b]:
		l.modulate.a = smoothstep(0.0, 0.7, _news_t) * smoothstep(5.0, 4.4, _news_t)
	_hint_left = maxf(_hint_left - delta, 0.0)
	var want: String = _hint if _hint_left > 0.0 else _text
	if _prompt.text != want and _prompt_a > 0.0:
		_prompt_a = move_toward(_prompt_a, 0.0, delta * 7.0)
	else:
		if _prompt.text != want:
			_prompt.text = want
		_prompt_a = move_toward(_prompt_a, 0.0 if want.is_empty() else 0.92, delta * 4.0)
	_prompt.modulate.a = _prompt_a
	_prompt.position.y = size.y * (0.80 - 0.09 * _gauge_a)
	_tube.visible = scope > 0.01
	if _tube.visible:
		(_tube.material as ShaderMaterial).set_shader_parameter("shut", scope)
		(_tube.material as ShaderMaterial).set_shader_parameter("aspect", size.x / maxf(size.y, 1.0))
	_gauge_a = move_toward(_gauge_a, 1.0 if gauge else 0.0, delta * 3.0)
	if gauge:
		_last = [gauge.tension, gauge.lo, gauge.hi, gauge.left, gauge.slipping]
	if rounds != _ammo_was:
		_ammo_was = rounds
		_ammo_a = 2.6
	_ammo_a = maxf(_ammo_a - delta, 0.0)
	queue_redraw()


## Натяжение лески: тонкая дуга, широкая тёплая часть и стрелка. Под ней остаток лески.
func _draw_gauge() -> void:
	var u: float = size.y / 1080.0
	var c: Vector2 = Vector2(size.x * 0.5, size.y * 1.02)
	var r: float = size.y * 0.245
	var a0: float = -PI * 0.5 - 0.62
	var span: float = 1.24
	var t: float = _last[0]
	var good: bool = t >= float(_last[1]) and t <= float(_last[2])
	draw_arc(c, r, a0, a0 + span, 96, Color(0, 0, 0, 0.30 * _gauge_a), 8.0 * u, true)
	draw_arc(c, r, a0, a0 + span, 96, Color(Style.PALE, 0.35 * _gauge_a), 2.0 * u, true)
	draw_arc(c, r, a0 + span * float(_last[1]), a0 + span * float(_last[2]), 64, Color(Style.WARM, (0.95 if good else 0.55) * _gauge_a), 6.0 * u, true)
	var d: Vector2 = Vector2.from_angle(a0 + span * t)
	draw_line(c + d * (r - 24.0 * u), c + d * (r + 15.0 * u), Color(0, 0, 0, 0.4 * _gauge_a), 6.0 * u, true)
	draw_line(c + d * (r - 23.0 * u), c + d * (r + 14.0 * u), Color(Style.PALE, _gauge_a), 3.0 * u, true)
	var w: float = 150.0 * u
	var y: float = size.y - 62.0 * u
	draw_line(Vector2(c.x - w * 0.5, y), Vector2(c.x + w * 0.5, y), Color(Style.PALE, 0.20 * _gauge_a), 2.0 * u, true)
	draw_line(Vector2(c.x - w * 0.5, y), Vector2(c.x - w * 0.5 + w * (1.0 - float(_last[3])), y), Color(Style.PALE, 0.85 * _gauge_a), 3.0 * u, true)


## Патроны чёрточками, видны пару секунд после выстрела.
func _draw_rounds() -> void:
	var u: float = size.y / 1080.0
	var a: float = clampf(_ammo_a, 0.0, 1.0) * _dot
	var step: float = 9.0 * u
	var x: float = size.x * 0.5 - step * (rounds_all - 1) * 0.5
	for i: int in rounds_all:
		var c: Color = Style.WARM if heavy > 0 and i < mini(heavy, rounds) else Style.PALE
		draw_line(Vector2(x + i * step, size.y * 0.915), Vector2(x + i * step, size.y * 0.930), Color(c, (0.85 if i < rounds else 0.18) * a), 3.0 * u, true)


func _draw() -> void:
	if _gauge_a > 0.01:
		_draw_gauge()
	if rounds >= 0 and _ammo_a > 0.01:
		_draw_rounds()
	if _dot <= 0.01:
		return
	var c: Vector2 = size * 0.5
	var r: float = maxf(size.y / 1080.0 * 2.6, 1.6)
	if zoom > 0.02:
		# При приближении вокруг точки проступает тонкое кольцо прицела.
		draw_arc(c, size.y * 0.045, 0.0, TAU, 96, Color(0.93, 0.91, 0.86, 0.22 * zoom), maxf(size.y / 1080.0 * 1.4, 1.0), true)
	draw_circle(c, r * 2.0, Color(0, 0, 0, 0.30 * _dot), true, -1.0, true)
	draw_circle(c, r, Color(0.93, 0.91, 0.86, lerpf(0.38, 0.95, _reach) * _dot), true, -1.0, true)
