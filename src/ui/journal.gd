class_name Journal
extends Control
## Журнал смотрителя: находки, существа, рекорды. Открывается по Tab, мир при этом не останавливается.

signal closed

const PAGES: Array[String] = ["Находки", "Чудища", "Достижения", "Рекорды"]
const ICONS: Array[String] = ["finds", "beasts", "deeds", "progress"]
const COND: Array[String] = ["rusty", "worn", "good", "mint"]

var main: Node
var page: int = 0
var _panel: PanelContainer
var _scrolls: Dictionary = {}
var _scroll: ScrollContainer


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	var back: ColorRect = ColorRect.new()
	back.color = Color(0.03, 0.045, 0.055, 0.55)
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(back)
	resized.connect(func() -> void: if visible: _build())


func open() -> void:
	visible = true
	_build()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func close() -> void:
	visible = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if visible and (event.is_action_pressed("pause") or event.is_action_pressed("journal") or event.is_action_pressed("use")):
		get_viewport().set_input_as_handled()
		close()


func _fs(v: float) -> int:
	return Style.px(self, v)


func _text(to: Node, text: String, fs: float, color: Color, bold: bool = false) -> Label:
	var l: Label = Style.label(_fs(fs), color, bold)
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	to.add_child(l)
	return l


func _build() -> void:
	if is_instance_valid(_scroll):
		_scrolls[_scroll.get_meta("page")] = _scroll.scroll_vertical
	if _panel:
		_panel.queue_free()
	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel", Style.sheet(_fs(34), 0.92))
	add_child(_panel)
	_panel.custom_minimum_size = Vector2(minf(size.x * 0.86, size.y * 1.45), size.y * 0.86)
	_panel.size = _panel.custom_minimum_size
	_panel.position = (size - _panel.size) * 0.5
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", _fs(12))
	_panel.add_child(box)
	var head: HBoxContainer = HBoxContainer.new()
	head.add_theme_constant_override("separation", _fs(9))
	box.add_child(head)
	_text(head, "Журнал", 34, Style.PALE, true)
	head.add_child(Control.new())
	for i: int in PAGES.size():
		var b: Button = Style.button(PAGES[i], Style.snug(self, 20.0, 1.15), "on" if i == page else "plain", ICONS[i])
		Tap.sort(b, "tab")
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b.pressed.connect(func() -> void:
			page = i
			_build())
		head.add_child(b)
	var gap: Control = Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(gap)
	head.add_child(Style.chip("scrap", Style.number(main.state.scrap), Style.snug(self, 22.0, 1.15), Style.WARM))
	head.add_child(Control.new())
	head.add_child(Style.chip("coin", Style.number(main.state.coins), Style.snug(self, 22.0, 1.15), Style.WARM))
	head.add_child(Control.new())
	var out: Button = Style.button(T.t("Закрыть  %s") % Settings.key_name("journal"), Style.snug(self, 20.0, 1.15), "plain", "leave")
	out.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	out.pressed.connect(close)
	head.add_child(out)
	box.add_child(Style.rule())
	_scroll = ScrollContainer.new()
	_scroll.set_meta("page", page)
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	Style.dress_scroll(_scroll, _fs(7))
	box.add_child(_scroll)
	var list: VBoxContainer = VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", _fs(8))
	_scroll.add_child(list)
	_fill(list)
	_scroll.set_deferred("scroll_vertical", int(_scrolls.get(page, 0)))
	_middle.call_deferred(_panel)


## Крупный текст может раздвинуть лист, поэтому середина ищется после раскладки.
func _middle(p: PanelContainer) -> void:
	if is_instance_valid(p):
		p.position = ((size - p.get_combined_minimum_size().max(p.size)) * 0.5).max(Vector2.ZERO)


func _fill(list: VBoxContainer) -> void:
	match PAGES[page]:
		"Находки": _finds(list)
		"Чудища": _beasts(list)
		"Достижения": _deeds(list)
		"Рекорды": _records(list)


func _grid(list: Node, columns: int) -> GridContainer:
	var g: GridContainer = GridContainer.new()
	g.columns = columns
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g.add_theme_constant_override("h_separation", _fs(26))
	g.add_theme_constant_override("v_separation", _fs(9))
	list.add_child(g)
	return g


func _cell(g: GridContainer, title: String, note: String, known: bool, warm: bool = false) -> void:
	var v: VBoxContainer = VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 0)
	var a: Label = _text(v, title, 20, (Style.WARM if warm else Style.PALE) if known else Color(Style.DIM, 0.45))
	a.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var b: Label = _text(v, note, 16, Style.DIM)
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	g.add_child(v)


func _finds(list: VBoxContainer) -> void:
	var own: Dictionary = main.state.collection
	_text(list, T.t("Собрано %d из %d") % [own.size(), Data.all_finds.size()], 22, Style.DIM)
	for group: String in Data.GROUPS:
		var all: Array[Dictionary] = Data.all_finds.filter(func(f: Dictionary) -> bool: return f["group"] == group)
		var got: int = all.filter(func(f: Dictionary) -> bool: return own.has(f["id"])).size()
		# О том, чего смотритель ещё не видел, журнал молчит.
		if got == 0 and group in ["story"]:
			continue
		_text(list, T.t("%s   %d из %d") % [T.t(Data.GROUPS[group]), got, all.size()], 24, Style.PALE, true)
		var g: GridContainer = _grid(list, 4)
		for f: Dictionary in all:
			if own.has(f["id"]):
				var e: Dictionary = own[f["id"]]
				var cond: String = main.agree(Data.balance["conditions"][int(e["best_condition"])]["name"], f["g"])
				_cell(g, f["name"], T.t("%s, %s, поймано %d") % [Style.kilos(e["best_kg"]), cond, int(e["count"])], true, int(e["best_condition"]) == 3)
			else:
				_cell(g, "· · ·", " ", false)


func _beasts(list: VBoxContainer) -> void:
	var own: Dictionary = main.state.creatures
	_text(list, T.t("Прогнано разных чудищ: %d из %d") % [own.size(), Data.creatures_by_id.size()], 22, Style.DIM)
	if own.size() < Data.creatures_by_id.size():
		_text(list, "Чем сильнее лампа, тем больше разных чудищ её замечает. Самые крупные выходят только на полный луч", 18, Style.DIM)
	for part: Array in [["day", "Дневные"], ["night", "Ночные"]]:
		_text(list, part[1], 24, Style.PALE, true)
		var g: GridContainer = _grid(list, 3)
		for id: String in Data.creatures_by_id:
			var c: Dictionary = Data.creatures_by_id[id]
			if c["time"] != part[0]:
				continue
			if own.has(id):
				_cell(g, c["name"], T.t("прогнано: %d") % int(own[id]), true)
			else:
				_cell(g, "· · ·", " ", false)


## Достижения по группам. Условия странных журнал не выдаёт, пока они не выполнены.
func _deeds(list: VBoxContainer) -> void:
	var s: GameState = main.state
	_text(list, T.t("Выполнено %d из %d") % [s.achievements.size(), Data.deeds.list.size()], 22, Style.DIM)
	for group: String in Data.deeds.groups:
		var all: Array = Data.deeds.list.filter(func(d: Dictionary) -> bool: return d["group"] == group)
		var got: int = all.filter(func(d: Dictionary) -> bool: return s.achievements.has(d["id"])).size()
		_text(list, T.t("%s   %d из %d") % [T.t(Data.deeds.groups[group]), got, all.size()], 24, Style.PALE, true)
		var g: GridContainer = _grid(list, 2)
		for d: Dictionary in all:
			if s.achievements.has(d["id"]):
				_cell(g, d["name"], d["text"], true, true)
			elif group == "strange":
				_cell(g, "· · ·", " ", false)
			else:
				_cell(g, d["name"], "%s   %s" % [T.t(d["text"]), _left(s, d)], true)


## Сколько уже есть: по самому отстающему условию.
func _left(s: GameState, d: Dictionary) -> String:
	var worst: String = ""
	var k: float = INF
	for key: String in d["need"]:
		var part: float = Data.deeds.value(s, key) / float(d["need"][key])
		if part < k:
			k = part
			worst = key
	var goal: float = d["need"][worst]
	if goal <= 1.0:
		return ""
	var have: float = minf(Data.deeds.value(s, worst), goal)
	if worst.ends_with("_sec"):
		return T.t("%d из %d мин") % [int(have / 60.0), int(goal / 60.0)]
	return T.t("%s из %s") % [Style.number(floorf(have)), Style.number(goal)]


func _records(list: VBoxContainer) -> void:
	Records.rank(list, main.state, self)
	list.add_child(Style.rule())
	Records.tiles(list, main.state, self, 2)
