class_name Style
extends RefCounted
## Вид интерфейса: системный шрифт с засечками, цвета из палитры игры.

const PALE: Color = Color("#d9d4c7")
const DIM: Color = Color("#9aa5a5")
const WARM: Color = Color("#e8b66b")
const DEEP: Color = Color("#10181d")
const ROSE: Color = Color("#dd9280")

static var _fonts: Dictionary = {}


static func font(bold: bool = false) -> Font:
	if not _fonts.has(bold):
		var f: SystemFont = SystemFont.new()
		f.font_names = PackedStringArray(["PT Serif", "Charter", "Georgia"])
		f.font_weight = 700 if bold else 400
		f.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
		f.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_AUTO
		_fonts[bold] = f
	return _fonts[bold]


## Размер текста от окна и настройки. В узком окне решает ширина.
static func px(ctrl: Control, base: float) -> int:
	var v: Vector2 = ctrl.get_viewport_rect().size
	return maxi(8, roundi(base * minf(v.y / 1080.0, v.x / 1700.0) * Settings.num("text_size")))


## Размер текста, который с настройкой «крупнее» растёт не дальше most: для узких мест, где строка не переносится.
static func snug(ctrl: Control, base: float, most: float) -> int:
	return roundi(px(ctrl, base) * minf(1.0, most / Settings.num("text_size")))


static func label(size: int, color: Color, bold: bool = false) -> Label:
	var l: Label = Label.new()
	l.add_theme_font_override("font", font(bold))
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.65))
	l.add_theme_constant_override("shadow_offset_x", 0)
	l.add_theme_constant_override("shadow_offset_y", maxi(1, size / 14))
	l.add_theme_constant_override("shadow_outline_size", maxi(2, size / 5))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


## Кнопка с обводкой. kind: "plain" обычная, "on" выбранная, "strong" главная (залита медью), "danger" опасная, "bare" без рамки.
## icon: значок из data/icons.json слева от надписи.
static func button(text: String, fs: int, kind: String = "plain", icon: String = "") -> Button:
	var b: Button = Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", font(kind == "strong"))
	b.add_theme_font_size_override("font_size", fs)
	if icon != "":
		b.icon = Icon.texture(icon, roundi(fs * 1.2))
		b.add_theme_constant_override("h_separation", roundi(fs * 0.45))
	dress(b, kind, fs)
	Tap.on(b, icon)
	return b


## Рамка, заливка и цвета надписи для всех состояний кнопки.
static func dress(b: Button, kind: String, fs: int) -> void:
	var text: Color = PALE
	var over: Color = Color("#f3e3c4")
	match kind:
		"on":
			text = WARM
			over = WARM
		"strong":
			text = DEEP
			over = DEEP
		"danger":
			text = ROSE
			over = Color("#f6d9cf")
	for row: Array in [["font_color", text], ["font_hover_color", over], ["font_pressed_color", over], ["font_hover_pressed_color", over], ["font_focus_color", text], ["font_disabled_color", Color(DIM, 0.75)],
			["icon_normal_color", text], ["icon_hover_color", over], ["icon_pressed_color", over], ["icon_hover_pressed_color", over], ["icon_focus_color", text], ["icon_disabled_color", Color(DIM, 0.75)]]:
		b.add_theme_color_override(row[0], row[1])
	for state: String in ["normal", "hover", "pressed", "disabled", "hover_pressed"]:
		b.add_theme_stylebox_override(state, box(kind, fs, state))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())


const FILLS: Dictionary = {
	# вид: заливка, рамка, заливка под мышью, рамка под мышью
	"plain": [Color(0.112, 0.148, 0.166, 0.95), Color(0.50, 0.43, 0.31, 0.75), Color(0.175, 0.205, 0.215, 1.0), Color(0.86, 0.68, 0.42, 1.0)],
	"on": [Color(0.250, 0.196, 0.118, 1.0), Color(0.91, 0.71, 0.42, 1.0), Color(0.290, 0.228, 0.140, 1.0), Color(0.91, 0.71, 0.42, 1.0)],
	"strong": [Color(0.800, 0.606, 0.345, 1.0), Color(0.93, 0.77, 0.51, 1.0), Color(0.905, 0.715, 0.440, 1.0), Color(1.0, 0.88, 0.66, 1.0)],
	"danger": [Color(0.165, 0.098, 0.088, 0.95), Color(0.66, 0.33, 0.26, 0.95), Color(0.420, 0.170, 0.125, 1.0), Color(0.86, 0.48, 0.38, 1.0)],
	"bare": [Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(0.175, 0.205, 0.215, 1.0), Color(0.86, 0.68, 0.42, 0.0)],
}


static func box(kind: String, fs: int, state: String = "normal") -> StyleBoxFlat:
	var c: Array = FILLS[kind]
	var hot: bool = state.begins_with("hover")
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = c[2] if hot else c[0]
	sb.border_color = c[3] if hot else c[1]
	if state == "pressed":
		sb.bg_color = (c[0] as Color).darkened(0.22)
		sb.border_color = c[3]
	elif state == "disabled":
		sb.bg_color = Color(0.085, 0.112, 0.126, 0.95)
		sb.border_color = Color(0.35, 0.37, 0.36, 0.55)
	sb.set_border_width_all(maxi(1, roundi(fs / 17.0)))
	sb.set_corner_radius_all(maxi(3, roundi(fs * 0.24)))
	sb.content_margin_left = roundi(fs * 0.65)
	sb.content_margin_right = roundi(fs * 0.65)
	sb.content_margin_top = roundi(fs * 0.26)
	sb.content_margin_bottom = roundi(fs * 0.30)
	return sb


## Кнопка, внутри которой своё содержимое: значок, две строки, цена. Содержимое кладётся в body.
## say: чем она называется для проверок с нажатиями.
static func card(say: String, fs: int, kind: String, body: Control, act: Callable) -> MarginContainer:
	var m: MarginContainer = MarginContainer.new()
	m.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var b: Button = button("", fs, kind)
	b.set_meta("say", say)
	Tap.sort(b, "tab")
	b.pressed.connect(act)
	m.add_child(b)
	var pad: MarginContainer = MarginContainer.new()
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side: Array in [["left", 0.62], ["right", 0.72], ["top", 0.26], ["bottom", 0.32]]:
		pad.add_theme_constant_override("margin_" + str(side[0]), roundi(fs * float(side[1])))
	pad.add_child(body)
	m.add_child(pad)
	for n: Node in [body] + body.find_children("*", "Control", true, false):
		(n as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	return m


## Большая кнопка во всю ширину: значок вплотную к надписи, посередине.
static func big(text: String, icon: String, fs: int, kind: String, act: Callable, on: bool = true) -> MarginContainer:
	var color: Color = {"strong": DEEP, "danger": ROSE, "on": WARM}.get(kind, PALE) if on else DIM
	var h: HBoxContainer = chip(icon, text, fs, color, true)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if kind == "strong" and on:
		# Тёмная надпись на меди читается без тени.
		(h.get_child(1) as Label).add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	var m: MarginContainer = card(text, fs, kind, h, act)
	(m.get_child(0) as Button).disabled = not on
	Tap.sort(m.get_child(0) as Button, Tap.kind(icon))
	return m


static func dress_scroll(s: ScrollContainer, wide: int) -> void:
	var bar: VScrollBar = s.get_v_scroll_bar()
	bar.custom_minimum_size.x = wide
	for row: Array in [["scroll", Color(0, 0, 0, 0.22)], ["grabber", Color(0.50, 0.43, 0.31, 0.85)], ["grabber_highlight", WARM], ["grabber_pressed", WARM]]:
		var sb: StyleBoxFlat = StyleBoxFlat.new()
		sb.bg_color = row[1]
		sb.set_corner_radius_all(wide / 2)
		sb.content_margin_left = wide * 0.5
		sb.content_margin_right = wide * 0.5
		bar.add_theme_stylebox_override(row[0], sb)


## Значок и надпись рядом: лом, монеты, готово, закрыто.
static func chip(icon: String, text: String, fs: int, color: Color, bold: bool = false) -> HBoxContainer:
	var h: HBoxContainer = HBoxContainer.new()
	h.add_theme_constant_override("separation", roundi(fs * 0.34))
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(Icon.node(icon, roundi(fs * 1.15), color))
	var l: Label = label(fs, color, bold)
	l.text = text
	h.add_child(l)
	return h


## Вкладка: значок над названием. dot: точка в углу, здесь есть что купить.
static func tab(text: String, icon: String, fs: int, on: bool, dot: bool = false) -> Button:
	var b: Button = button(text, fs, "on" if on else "plain", icon)
	Tap.sort(b, "tab")
	b.icon = Icon.texture(icon, roundi(fs * 1.65))
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_constant_override("h_separation", 0)
	for state: String in ["normal", "hover", "pressed", "disabled", "hover_pressed"]:
		var sb: StyleBoxFlat = b.get_theme_stylebox(state)
		sb.content_margin_left = roundi(fs * 0.3)
		sb.content_margin_right = roundi(fs * 0.3)
		sb.content_margin_top = roundi(fs * 0.46)
		sb.content_margin_bottom = roundi(fs * 0.10)
	if dot:
		b.draw.connect(func() -> void: b.draw_circle(Vector2(b.size.x - fs * 0.62, fs * 0.62), fs * 0.24, WARM, true, -1.0, true))
	return b


## Тёмный лист с тонкой медной рамкой: общий для меню, верстака и журнала.
static func sheet(margin: int, alpha: float = 0.90) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = Color(0.055, 0.080, 0.095, alpha)
	sb.border_color = Color(0.35, 0.30, 0.22, 0.55)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(3)
	sb.set_content_margin_all(margin)
	return sb


static func dress_slider(s: HSlider, fs: int) -> void:
	var rail: StyleBoxFlat = StyleBoxFlat.new()
	rail.bg_color = Color(0.24, 0.28, 0.30)
	rail.set_corner_radius_all(roundi(fs * 0.12))
	rail.content_margin_top = fs * 0.12
	rail.content_margin_bottom = fs * 0.12
	var full: StyleBoxFlat = rail.duplicate()
	full.bg_color = Color(0.62, 0.49, 0.30)
	s.add_theme_stylebox_override("slider", rail)
	s.add_theme_stylebox_override("grabber_area", full)
	s.add_theme_stylebox_override("grabber_area_highlight", full)
	s.add_theme_icon_override("grabber", Icon.texture("knob", roundi(fs * 0.95)))
	s.add_theme_icon_override("grabber_highlight", Icon.texture("knob_on", roundi(fs * 0.95)))


static func rule() -> ColorRect:
	var r: ColorRect = ColorRect.new()
	r.color = Color(0.35, 0.30, 0.22, 0.45)
	r.custom_minimum_size.y = 1
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


## 12345 -> «12 345», по-английски «12,345»
static func number(v: Variant) -> String:
	var s: String = str(absi(int(v)))
	var out: String = ""
	while s.length() > 3:
		out = ("," if T.english else "\u00a0") + s.right(3) + out
		s = s.left(s.length() - 3)
	return ("-" if int(v) < 0 else "") + s + out


static func plural(n: int, one: String, few: String, many: String) -> String:
	if T.english:
		return T.t(one if absi(n) == 1 else many)
	var d: int = absi(n) % 100
	if d > 10 and d < 20:
		return many
	d %= 10
	return one if d == 1 else (few if d > 1 and d < 5 else many)


static func coins(n: int) -> String:
	return "%s %s" % [number(n), plural(n, "монета", "монеты", "монет")]


static func kilos(kg: float) -> String:
	return (T.dot(str(snappedf(kg, 0.1))) if kg < 100.0 else number(roundi(kg))) + T.t(" кг")
