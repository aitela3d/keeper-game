class_name Menu
extends Control
## Пауза и настройки. Шесть страниц, внизу объяснение того, на что наведена мышь.

signal resumed
signal quit_asked
signal wipe_asked

const TRACKS: Array[String] = ["по очереди", "1. Тихая вода", "2. Старый приёмник", "3. Дальний свет", "4. Долгая вахта", "без музыки"]
const DAYS: Array[int] = [30, 60, 120]
const PAGES: Array[String] = ["Звук", "Картинка", "Детали", "Управление", "Игра", "Прогресс"]
const ICONS: Array[String] = ["sound", "picture", "details", "controls", "game", "progress"]

var main: Node
var _panel: PanelContainer
var _box: VBoxContainer
var _list: VBoxContainer
var _scroll: ScrollContainer
var _about: Label
var _page: int = 0
var _waiting: String = ""
var _dots: Label
## Открыт вопрос об удалении прогресса, и поле для слова.
var _sure: bool = false
var _word: LineEdit


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	var back: ColorRect = ColorRect.new()
	back.color = Color(0.03, 0.045, 0.055, 0.62)
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(back)
	resized.connect(_build)


## За меню мир стоит, поэтому без движения мыши и клавиш рисовать его часто незачем.
## Через несколько секунд меню отдыхает, а от первого же движения просыпается.
const REST_AFTER: float = 4.0
const REST_FPS: int = 10
var _still: float = 0.0
var _resting: bool = false


func _process(delta: float) -> void:
	if not visible:
		return
	_still += delta
	if _still > REST_AFTER and not _resting:
		_resting = true
		Engine.max_fps = REST_FPS


func _wake() -> void:
	_still = 0.0
	if _resting:
		_resting = false
		if get_window().has_focus():
			Engine.max_fps = int(Settings.values["fps"])


func open() -> void:
	visible = true
	_wake()
	_waiting = ""
	_sure = false
	_build()


func _fs(base: float) -> int:
	return Style.px(self, base)


## Лист одного размера на всех страницах: вкладки и нижние кнопки не прыгают.
func _build() -> void:
	if not visible:
		return
	var keep: int = _scroll.scroll_vertical if is_instance_valid(_scroll) and _scroll.get_meta("page") == _page else 0
	if _panel:
		_panel.queue_free()
	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel", Style.sheet(_fs(28), 0.95))
	_panel.modulate.a = 0.0
	add_child(_panel)
	var big: float = Settings.num("text_size")
	_panel.custom_minimum_size = Vector2(minf(size.x * 0.96, maxf(_fs(900), size.y * 0.80)), size.y * minf(0.80 + 0.32 * maxf(0.0, big - 1.0), 0.95))
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", _fs(11))
	_panel.add_child(_box)
	var title: Label = Style.label(_fs(34), Style.PALE, true)
	title.text = "Смотритель"
	_box.add_child(title)
	var tabs: HBoxContainer = HBoxContainer.new()
	tabs.add_theme_constant_override("separation", _fs(7))
	for i: int in PAGES.size():
		var b: Button = Style.tab(PAGES[i], ICONS[i], _fs(19), i == _page)
		b.pressed.connect(func() -> void:
			_page = i
			_waiting = ""
			_sure = false
			_build())
		tabs.add_child(b)
	_box.add_child(tabs)
	_scroll = ScrollContainer.new()
	_scroll.set_meta("page", _page)
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	Style.dress_scroll(_scroll, _fs(7))
	_box.add_child(_scroll)
	var pad: MarginContainer = MarginContainer.new()
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for side: Array in [["left", 6], ["right", 14], ["top", 6], ["bottom", 6]]:
		pad.add_theme_constant_override("margin_" + str(side[0]), _fs(side[1]))
	_scroll.add_child(pad)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", _fs([12, 7, 7, 12, 12, 11][_page]))
	pad.add_child(_list)
	match _page:
		0: _sound()
		1: _picture()
		2: _details()
		3: _controls()
		4: _game()
		5: _progress()
	_about = Style.label(_fs(18), Style.DIM)
	_about.custom_minimum_size = Vector2(_fs(720), _fs(50))
	_about.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_about.visible = _page != 5
	_box.add_child(_about)
	_box.add_child(Style.rule())
	var foot: HBoxContainer = HBoxContainer.new()
	foot.add_theme_constant_override("separation", _fs(10))
	_box.add_child(foot)
	foot.add_child(Style.big("Продолжить", "play", _fs(23), "strong", _close))
	foot.add_child(Style.big("Сохранить и выйти", "leave", _fs(23), "plain", func() -> void: quit_asked.emit()))
	_panel.reset_size()
	_scroll.set_deferred("scroll_vertical", keep)
	await get_tree().process_frame
	if is_instance_valid(_panel):
		_panel.position = ((size - _panel.size) * 0.5).max(Vector2.ZERO)
		_panel.modulate.a = 1.0


# --- Прогресс

func _progress() -> void:
	if _sure:
		_ask()
		return
	Records.rank(_list, main.state, self)
	Records.tiles(_list, main.state, self, 3 if Settings.num("text_size") < 1.3 else 2)
	# Удаление стоит в самом низу, отдельно от остального.
	var gap: Control = Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_list.add_child(gap)
	_list.add_child(Style.rule())
	var h: HBoxContainer = HBoxContainer.new()
	h.add_theme_constant_override("separation", _fs(18))
	_list.add_child(h)
	var note: Label = Style.label(_fs(17), Style.DIM)
	note.text = "Игра начнётся с самого начала. Настройки останутся"
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	note.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(note)
	var b: Button = Style.button("Удалить прогресс", _fs(20), "danger", "trash")
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(func() -> void:
		_sure = true
		_build())
	h.add_child(b)


## Слово, которое нужно напечатать, чтобы удалить прогресс. Подходит на любом из двух языков.
static func says_delete(text: String) -> bool:
	return text.strip_edges().to_lower() in ["удалить", "delete"]


func _ask() -> void:
	_list.alignment = BoxContainer.ALIGNMENT_CENTER
	_list.add_theme_constant_override("separation", _fs(18))
	for row: Array in [["Удалить весь прогресс?", 30, Style.PALE, true], ["Пропадут находки, улучшения, лом, монеты, ранг и достижения. Вернуть их в игре будет нельзя", 20, Style.PALE, false], [T.t("Чтобы подтвердить, напиши слово «%s»") % T.t("удалить"), 20, Style.WARM, false]]:
		var l: Label = Style.label(_fs(row[1]), row[2], row[3])
		l.text = row[0]
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_list.add_child(l)
	_word = LineEdit.new()
	_word.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_word.max_length = 16
	_word.context_menu_enabled = false
	_word.caret_blink = true
	_word.custom_minimum_size = Vector2(_fs(360), _fs(48))
	_word.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_word.add_theme_font_override("font", Style.font())
	_word.add_theme_font_size_override("font_size", _fs(24))
	_word.add_theme_color_override("font_color", Style.PALE)
	_word.add_theme_color_override("caret_color", Style.WARM)
	_word.add_theme_stylebox_override("normal", Style.box("plain", _fs(22)))
	_word.add_theme_stylebox_override("focus", Style.box("plain", _fs(22), "hover"))
	_list.add_child(_word)
	var h: HBoxContainer = HBoxContainer.new()
	h.add_theme_constant_override("separation", _fs(10))
	_list.add_child(h)
	h.add_child(Style.big("Отмена", "undo", _fs(22), "plain", _unask))
	var act: Callable = func() -> void:
		if says_delete(_word.text):
			wipe_asked.emit()
	# Кнопка оживает, только когда слово напечатано целиком.
	var arm: Callable = func(on: bool) -> void:
		if h.get_child_count() > 1:
			h.get_child(1).free()
		h.add_child(Style.big("Удалить прогресс", "trash", _fs(22), "danger", act, on))
	arm.call(false)
	_word.text_changed.connect(func(t: String) -> void: arm.call(says_delete(t)))
	_word.text_submitted.connect(func(_t: String) -> void: act.call())
	_word.grab_focus.call_deferred()


func _unask() -> void:
	_sure = false
	_build()


func _sound() -> void:
	var at: int = 0 if Settings.values["music_turns"] else int(Settings.values["music_track"]) + 1
	_choice("Музыка", TRACKS, at, func(i: int) -> void:
		Settings.values["music_turns"] = i == 0
		if i > 0:
			Settings.values["music_track"] = i - 1
		Settings.put("music_turns", i == 0), func(_i: int) -> String: return "По очереди: мелодии сменяются раз в несколько минут, а в особые моменты звучит отдельная")
	_slider("Громкость: общая", "vol_master", 0.0, 1.0, "Меняет сразу все звуки")
	_slider("Громкость: музыка", "vol_music", 0.0, 1.0, "Только фоновая музыка")
	_slider("Громкость: волны, ветер, дождь", "vol_ambient", 0.0, 1.0, "Волны, ветер, дождь и гром. Меняется только звук, а не сама погода")
	_slider("Громкость: выстрелы, шаги", "vol_effects", 0.0, 1.0, "Гарпун, винтовка, лебёдка, шаги, двери")
	_slider("Громкость: чудища", "vol_creatures", 0.0, 1.0, "Крики, шаги и плеск чудищ. На нуле их совсем не слышно")
	_slider("Громкость: кнопки и покупки", "vol_ui", 0.0, 1.0, "Нажатия в меню, журнале и на верстаке и звук кассы при покупке")


## Выбор из таблицы data/quality.json. part: деталь набора, тогда набор станет «Своим».
func _pick(text: String, key: String, part: bool = false) -> void:
	var rows: Array = Quality.data()[key]
	var by_id: bool = Settings.values[key] is String
	var at: int = rows.find(Quality.row(key))
	_choice(text, rows.map(func(r: Dictionary) -> String: return r["name"]), at, func(i: int) -> void:
		var v: Variant = rows[i]["id"] if by_id else i
		if part:
			Quality.tune(key, v)
		else:
			Settings.put(key, v)
		_count_dots(), func(i: int) -> String: return rows[i]["about"])


func _count_dots() -> void:
	if not is_instance_valid(_dots):
		return
	var n: Vector2i = Quality.inside(get_viewport_rect().size)
	var out: Vector2i = Vector2i(get_viewport_rect().size)
	_dots.text = T.t("Рисуется %d × %d%s") % [n.x, n.y, "" if n.x == out.x else T.t(", на экране %d × %d") % [out.x, out.y]]


func _yes(text: String, key: String, about: String, part: bool = false) -> void:
	_choice(text, ["Есть", "Нет"], 0 if Settings.values[key] else 1, func(i: int) -> void:
		if part:
			Quality.tune(key, i == 0)
		else:
			Settings.put(key, i == 0), func(_i: int) -> String: return about)


func _picture() -> void:
	var presets: Dictionary = Quality.data()["presets"]
	var ids: Array = presets.keys()
	# «Своё» появляется, только когда детали уже тронуты руками.
	if Settings.values["quality"] != "custom":
		ids.erase("custom")
	_choice("Качество графики", ids.map(func(k: String) -> String: return presets[k]["name"]), maxi(0, ids.find(Settings.values["quality"])), func(i: int) -> void: Quality.choose(ids[i]), func(i: int) -> String: return presets[ids[i]]["about"])
	_pick("Разрешение", "resolution")
	_pick("Apple MetalFX", "metalfx")
	_dots = Style.label(_fs(17), Color(Style.DIM, 0.85))
	_dots.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_list.add_child(_dots)
	_count_dots()
	_pick("Соотношение сторон", "aspect")
	_yes("Вертикальная синхронизация", "vsync", "Без неё картинка может «рваться» при повороте. Нагрузку не меняет")
	var rates: Array = Quality.data()["fps"]
	_choice("Кадров в секунду", rates.map(func(f: float) -> String: return T.t("до %d") % int(f)), maxi(0, rates.find(float(Settings.values["fps"]))), func(i: int) -> void: Settings.put("fps", int(rates[i])), func(i: int) -> String: return ["Нагрузка вдвое меньше, движение не такое плавное", "Нагрузка на треть меньше, движение почти плавное", "Самое плавное движение"][i])
	_slider("Яркость", "brightness", 0.6, 1.6, "Если ночью совсем ничего не видно, прибавь")
	_pick("Контраст", "contrast")
	_slider("Угол обзора", "fov", 60.0, 95.0, "Чем больше, тем больше помещается в кадр")
	_choice("Окно", ["На весь экран", "Обычное"], 0 if Settings.values["fullscreen"] else 1, func(i: int) -> void: Settings.put("fullscreen", i == 0))


func _details() -> void:
	_pick("Детализация текстур", "textures", true)
	_pick("Детализация моделей", "models", true)
	_pick("Тени", "shadows", true)
	_pick("Вода", "water", true)
	_pick("Туман над водой", "fog", true)
	_pick("Сглаживание", "aa", true)
	_pick("Чёткость", "sharp")
	_yes("Ореолы вокруг ламп", "glow", "Мягкое свечение у ярких ламп и солнца", true)
	_yes("Затенение в углах", "corners", "Мягкая тень под бочками, ящиками и в стыках. У гарпуна отключается сама: в море её не видно", true)
	_yes("Капли на экране", "drops", "Редкие брызги на стекле в дождь и в шторм")


func _controls() -> void:
	_slider("Чувствительность мыши", "mouse", 0.2, 3.0, "При приближении прицел сам двигается медленнее")
	# Два столбца: страница помещается на экран и с самым крупным текстом.
	var grid: GridContainer = GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", _fs(36))
	grid.add_theme_constant_override("v_separation", _fs(8))
	_list.add_child(grid)
	for action: String in Settings.KEYS:
		var h: HBoxContainer = _row(Settings.KEY_NAMES[action], "Щёлкни по клавише справа, затем нажми новую. Esc отменяет", grid, 200)
		var b: Button = Style.button("нажми…" if _waiting == action else Settings.key_name(action), _fs(19), "on" if _waiting == action else "plain")
		b.custom_minimum_size.x = _fs(126)
		b.pressed.connect(func() -> void:
			_waiting = action
			_build())
		h.add_child(b)
	var back: Button = Style.button("Вернуть исходные клавиши", _fs(19), "plain", "undo")
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	back.pressed.connect(func() -> void:
		Settings.reset_keys()
		_build())
	_list.add_child(back)


func _game() -> void:
	_choice("Язык", ["Русский", "English"], 1 if Settings.values["language"] == "en" else 0, func(i: int) -> void:
		Settings.put("language", ["ru", "en"][i])
		_build(), func(_i: int) -> String: return "Все надписи в игре, журнале и на табличке")
	_choice("Длина суток", ["30 минут", "60 минут", "120 минут"], maxi(0, DAYS.find(int(Settings.values["day_minutes"]))), func(i: int) -> void: Settings.put("day_minutes", DAYS[i]), func(_i: int) -> String: return "Сколько длятся полные сутки: рассвет, день, закат и ночь")
	_slider("Качание камеры", "sway", 0.0, 1.0, "Покачивание при ходьбе и дрожь от выстрела. Ноль выключает")
	_slider("Размер текста", "text_size", 0.8, 1.5, "")


func _input(event: InputEvent) -> void:
	if not visible:
		return
	_wake()
	if _waiting != "" and event is InputEventKey and event.pressed and not event.echo:
		var code: Key = (event as InputEventKey).physical_keycode
		if code != KEY_ESCAPE:
			Settings.bind(_waiting, code)
		_waiting = ""
		get_viewport().set_input_as_handled()
		_build()
	elif event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		if _sure:
			_unask()
		else:
			_close()


func _close() -> void:
	_wake()
	visible = false
	resumed.emit()


func _row(text: String, about: String = "", to: Container = null, wide: float = 370) -> HBoxContainer:
	var h: HBoxContainer = HBoxContainer.new()
	h.add_theme_constant_override("separation", _fs(22))
	h.mouse_filter = Control.MOUSE_FILTER_PASS
	var l: Label = Style.label(_fs(21), Style.DIM)
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	l.custom_minimum_size.x = _fs(wide)
	h.add_child(l)
	(to if to else _list).add_child(h)
	h.mouse_entered.connect(func() -> void: _about.text = about)
	return h


func _slider(text: String, key: String, lo: float, hi: float, about: String) -> void:
	var h: HBoxContainer = _row(text, about)
	var s: HSlider = HSlider.new()
	s.min_value = lo
	s.max_value = hi
	s.step = (hi - lo) / 100.0
	s.value = Settings.num(key)
	s.custom_minimum_size = Vector2(_fs(300), _fs(32))
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.mouse_filter = Control.MOUSE_FILTER_PASS
	s.focus_mode = Control.FOCUS_NONE
	# Колесо листает страницу, а не сбивает настройку.
	s.scrollable = false
	Style.dress_slider(s, _fs(20))
	h.add_child(s)
	var l: Label = Style.label(_fs(19), Style.PALE)
	l.custom_minimum_size.x = _fs(64)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	h.add_child(l)
	var tell: Callable = func(v: float) -> void:
		l.text = "%d°" % roundi(v) if key == "fov" else "%d%%" % roundi(v * 100.0)
	tell.call(s.value)
	s.value_changed.connect(func(v: float) -> void:
		Settings.put(key, v)
		tell.call(v))


## Выбор: рамка, внутри стрелки по краям и значение посередине. Щелчок по значению тоже листает вперёд.
func _choice(text: String, options: Array, at: int, act: Callable, about: Callable = Callable()) -> void:
	var h: HBoxContainer = _row(text)
	var state: Array[int] = [at]
	var fs: int = _fs(20)
	var frame: HBoxContainer = HBoxContainer.new()
	frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	frame.add_theme_constant_override("separation", _fs(5))
	h.add_child(frame)
	var mid: Button = Style.button(options[at], fs)
	Tap.sort(mid, "switch")
	mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mid.custom_minimum_size.x = _fs(270)
	mid.mouse_filter = Control.MOUSE_FILTER_PASS
	var tell: Callable = func() -> void: _about.text = about.call(state[0]) if about.is_valid() else ""
	h.mouse_entered.connect(tell)
	var step: Callable = func(d: int) -> void:
		state[0] = wrapi(state[0] + d, 0, options.size())
		mid.text = options[state[0]]
		act.call(state[0])
		tell.call()
	mid.pressed.connect(func() -> void: step.call(1))
	for side: Array in [["prev", -1], ["", 0], ["next", 1]]:
		if side[1] == 0:
			frame.add_child(mid)
			continue
		var b: Button = Style.button("", fs, "plain", side[0])
		b.mouse_filter = Control.MOUSE_FILTER_PASS
		b.pressed.connect(func() -> void: step.call(side[1]))
		frame.add_child(b)
