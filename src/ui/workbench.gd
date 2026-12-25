class_name Workbench
extends Control
## Верстак: слева список улучшений, справа живая деталь на своём месте. Покупка собирает её на глазах.

signal closed

const COLUMN: float = 0.40
## Имя вкладки внешнего вида среди веток улучшений.
const LOOK: String = "look"
## Карточка тяжёлых патронов и места сменных деталей: значок и чей вид показывает камера.
const AMMO: String = "ammo"
const PARTS: Dictionary = {"h_drive": "harpoon.winch", "h_head": "harpoon.tip", "r_main": "rifle.barrel", "r_grip": "rifle.stock"}
## Исходный материал там, где отделка меняет не краску, а саму поверхность.
const BASE: Dictionary = {"walls": "stone", "floor": "roomflag"}
const LABELS: Dictionary = {
	"range": ["Дальность", "%.0f м"], "speed": ["Скорость гарпуна", "%.0f м/с"], "reel_factor": ["Время подъёма", "%.0f%%"], "reel_kg_scale": ["Тяга", "%.0f"], "back": ["Возврат после промаха", "%.1f с"],
	"max_kg": ["Предел веса", "%.0f кг"], "damage": ["Урон", "%.0f"], "item_radius": ["Захват", "%.2f м"], "zoom": ["Приближение", "×%.1f"], "reload": ["Зарядка", "%.1f с"],
	"r_damage": ["Урон", "%.0f"], "r_cycle": ["Между выстрелами", "%.1f с"], "r_zoom": ["Приближение", "×%.1f"], "r_sway": ["Покачивание", "%.2f°"], "r_kick": ["Отдача", "%.0f%%"], "r_rounds": ["Патронов", "%.0f"], "r_reload": ["Перезарядка", "%.1f с"],
	"fish_kg": ["Рыба до", "%.0f кг"], "zone": ["Зона натяжения", "%.0f%%"], "fish_speed": ["Скорость намотки", "%.0f%%"], "bite": ["Ожидание поклёвки", "%.0f%%"], "fish_rare": ["Редкая рыба", "×%.1f"], "nets_hour": ["Рыбы в час", "%.0f"], "crane_hour": ["Предметов в час", "%.0f"],
	"tier": ["Глубина находок", "%.0f"], "lamp_power": ["Яркость", "%.0f%%"], "rare": ["Редкие вещи", "×%.2f"], "beam_width": ["Ширина луча", "%.0f%%"], "night_rare": ["Редкие вещи ночью", "×%.2f"], "flicker": ["Мигание", "%.0f%%"],
	"search": ["Прожекторов", "%.0f"], "supply_night": ["Ожидание добычи ночью", "%.0f%%"], "radar_m": ["Обзор", "%.0f м"], "supply": ["Ожидание добычи", "%.0f%%"], "scrap_k": ["Лом с находок", "%.0f%%"], "box": ["Ящик", "%.0f мест"], "dock_k": ["Цена улова с причала", "%.0f%%"],
}

var main: Node
var cam: Camera3D
var branch: String = "harpoon"
var item: String = ""
## Вкладка «Вид»: выбранное место и примеряемая отделка.
var slot: String = "walls"
var pick: String = ""

var _light: OmniLight3D
var _views: Dictionary
var _panel: PanelContainer
var _scroll: ScrollContainer
var _pose: Transform3D
var _fov: float = 60.0
var _dist: float = 1.5
var _space: String = ""
var _sway: float = 0.0
var _dark: ColorRect
var _cut: float = 0.0
var _just: String = ""


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	_views = Data.read_json("res://data/bench.json")
	_dark = ColorRect.new()
	_dark.color = Color(0.02, 0.03, 0.035, 0.0)
	_dark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_dark)
	cam = Camera3D.new()
	cam.near = 0.04
	cam.far = 2200.0
	main.add_child(cam)
	_light = OmniLight3D.new()
	_light.light_color = Color("#ffd2a0")
	_light.omni_range = 7.0
	_light.omni_attenuation = 1.0
	_light.visible = false
	_light.light_volumetric_fog_energy = 0.0
	main.add_child(_light)
	resized.connect(func() -> void: if visible: _build())


func open() -> void:
	visible = true
	_just = ""
	if item == "" and branch != LOOK:
		item = _first(branch)
	if branch == LOOK:
		choose(slot)
	cam.make_current()
	_go(true)
	_build()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func close() -> void:
	visible = false
	main.looks.all(main.state)
	_light.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	closed.emit()


## Самое доступное улучшение ветки.
func _first(b: String) -> String:
	var best: String = ""
	var price: float = INF
	for it: Dictionary in Data.upgrades.items:
		if it["branch"] != b:
			continue
		var n: Dictionary = Data.upgrades.next(main.state, it["id"])
		if best == "":
			best = it["id"]
		if not n.is_empty() and Data.upgrades.barrier(main.state, it["id"]) in ["", "scrap"] and float(n["price"]) < price:
			price = n["price"]
			best = it["id"]
	return best


# --- Камера

func _view(id: String, level: int) -> Dictionary:
	var v: Dictionary = _views["views"]
	return v.get("%s.%d" % [id, level], v.get(id, _views["default"]))


func _go(at_once: bool = false) -> void:
	var at: String = "rifle.magazine" if item == AMMO else PARTS.get(item, item)
	var lv: int = Upgrades.level(main.state, at)
	var v: Dictionary = Data.decor.slots[slot]["view"] if branch == LOOK else _view(at, lv if _just == item or at != item else lv + 1)
	var pos: Vector3 = _vec(v["pos"])
	var look: Vector3 = _vec(v["look"])
	if v.get("gun", false):
		main.harpoon.pose(0.0, -0.06)
		var x: Transform3D = main.harpoon.part("pitch").global_transform
		pos = x * pos
		look = x * look
	elif v.get("rack", false):
		pos = main.rifle.rack() * pos
		look = main.rifle.rack() * look
	var next_space: String = v.get("space", "")
	if next_space != "":
		var room: Node3D = main.rooms.card if next_space == "card" else main.rooms.shop
		pos = room.to_global(pos)
		look = room.to_global(look)
	var was: Transform3D = _pose
	_pose = Transform3D(Basis.looking_at(look - pos), pos)
	_fov = v["fov"]
	_dist = pos.distance_to(look)
	_light.position = pos + (look - pos) * 0.25 + Vector3.UP * 0.4
	_light.omni_range = maxf(_dist * 2.6, 3.0)
	_light.visible = next_space == ""
	if next_space != _space or at_once or was.origin.distance_to(pos) > 0.6:
		cam.global_transform = _pose
		_cut = 0.0 if at_once else 1.0
	_space = next_space
	main.bench_space = _space


static func _vec(a: Array) -> Vector3:
	return Vector3(a[0], a[1], a[2])


func _process(delta: float) -> void:
	if not visible:
		return
	_sway += delta
	_cut = move_toward(_cut, 0.0, delta * 3.2)
	_dark.color.a = _cut
	var b: Basis = _pose.basis * Basis.from_euler(Vector3(sin(_sway * 0.31) * 0.012, sin(_sway * 0.23) * 0.022, 0)) * main.player.shake_basis(delta)
	cam.global_transform = cam.global_transform.interpolate_with(Transform3D(b, _pose.origin), 1.0 - exp(-delta * 5.0))
	cam.fov = lerpf(cam.fov, _fov, 1.0 - exp(-delta * 6.0))
	# Деталь стоит в центре свободной части экрана, справа от списка.
	var aspect: float = size.x / maxf(size.y, 1.0)
	cam.h_offset = -tan(deg_to_rad(cam.fov) * 0.5) * aspect * _dist * COLUMN
	_light.light_energy = lerpf(0.35, 1.6, main.clock.night_amount()) * clampf(_dist * _dist * 0.22, 0.5, 7.0)


func _unhandled_input(event: InputEvent) -> void:
	if visible and (event.is_action_pressed("pause") or event.is_action_pressed("use") or event.is_action_pressed("journal")):
		get_viewport().set_input_as_handled()
		close()


# --- Лист

func _fs(v: float) -> int:
	return Style.px(self, v)


## Сверху вниз: что есть в кошельке, разделы, карточки, а внизу выбранное и одна большая кнопка.
## Кнопка улучшения всегда на одном месте, искать её не нужно.
func _build() -> void:
	var keep: int = _scroll.scroll_vertical if is_instance_valid(_scroll) and _scroll.get_meta("branch") == branch else 0
	if _panel:
		_panel.queue_free()
	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel", Style.sheet(_fs(24), 0.94))
	add_child(_panel)
	_panel.position = Vector2(size.x * 0.025, size.y * 0.045)
	_panel.custom_minimum_size = Vector2(size.x * COLUMN - size.x * 0.025, size.y * 0.91)
	_panel.size = _panel.custom_minimum_size
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", _fs(12))
	_panel.add_child(box)
	var top: HBoxContainer = HBoxContainer.new()
	top.add_theme_constant_override("separation", _fs(16))
	box.add_child(top)
	var title: Label = _text(top, "Верстак", 31, Style.PALE, true)
	title.add_theme_font_size_override("font_size", _snug(31.0, 1.06))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(Style.chip("scrap", T.t("%s лома") % Style.number(main.state.scrap), _snug(21.0, 1.06), Style.WARM if branch != LOOK else Style.DIM, branch != LOOK))
	top.add_child(Style.chip("coin", Style.coins(main.state.coins), _snug(21.0, 1.06), Style.WARM if branch == LOOK else Style.DIM, branch == LOOK))
	var tabs: HBoxContainer = HBoxContainer.new()
	tabs.add_theme_constant_override("separation", _fs(7))
	box.add_child(tabs)
	for b: Dictionary in Data.upgrades.branches + [{"id": LOOK, "name": "Отделка"}]:
		var t: Button = Style.tab(b["name"], b["id"], _snug(18.0, 1.16), b["id"] == branch, _worth(b["id"]))
		t.pressed.connect(func() -> void:
			branch = b["id"]
			_just = ""
			main.looks.all(main.state)
			if branch == LOOK:
				choose(slot)
			else:
				item = _first(branch)
			_go()
			_build())
		tabs.add_child(t)
	_scroll = ScrollContainer.new()
	_scroll.set_meta("branch", branch)
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	Style.dress_scroll(_scroll, _fs(7))
	box.add_child(_scroll)
	var side: MarginContainer = MarginContainer.new()
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side.add_theme_constant_override("margin_right", _fs(12))
	_scroll.add_child(side)
	var list: VBoxContainer = VBoxContainer.new()
	list.add_theme_constant_override("separation", _fs(7))
	side.add_child(list)
	if branch == LOOK:
		_looks(list)
	else:
		for it: Dictionary in Data.upgrades.items:
			if it["branch"] == branch:
				_row(list, it["id"], it["name"], (it["levels"] as Array).size())
		if branch == "light" and Data.upgrades.total(main.state) >= Data.upgrades.count_all():
			_row(list, Data.upgrades.endless["id"], Data.upgrades.endless["name"], 0)
		if branch == "rifle" and main.rifle.have():
			_ammo(list)
		if branch == "harpoon" or branch == "rifle":
			_slots(list)
	_detail(box)
	var back: Button = Style.button(T.t("Отойти  %s") % Settings.key_name("use"), _fs(20), "plain", "leave")
	back.pressed.connect(close)
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(back)
	_scroll.set_deferred("scroll_vertical", keep)


func _snug(v: float, most: float) -> int:
	return Style.snug(self, v, most)


## Есть ли в разделе то, на что хватает лома или монет.
func _worth(b: String) -> bool:
	if b == LOOK:
		return false
	return Data.upgrades.items.any(func(it: Dictionary) -> bool: return it["branch"] == b and Data.upgrades.barrier(main.state, it["id"]) == "")


func _text(to: Node, text: String, fs: float, color: Color, bold: bool = false) -> Label:
	var l: Label = Style.label(_fs(fs), color, bold)
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	to.add_child(l)
	return l


## Строка с переносом: длинные пояснения не раздвигают лист.
func _par(to: Node, text: String, fs: float, color: Color, bold: bool = false) -> Label:
	var l: Label = _text(to, text, fs, color, bold)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


## Значок в рамке, название, под ним уровни или пояснение, справа цена или состояние.
func _card(list: Container, id: String, icon: String, title: String, under: Control, right: Control, act: Callable) -> void:
	var on: bool = id == (slot if branch == LOOK else item)
	var h: HBoxContainer = HBoxContainer.new()
	h.add_theme_constant_override("separation", _fs(13))
	h.add_child(Icon.node(icon, _snug(32.0, 1.2), Style.WARM if on else Style.PALE))
	var v: VBoxContainer = VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	v.add_theme_constant_override("separation", _fs(3))
	h.add_child(v)
	_text(v, title, 21, Style.WARM if on else Style.PALE, true)
	v.add_child(under)
	if right:
		right.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(right)
	var c: Control = Style.card(title, _fs(20), "on" if on else "plain", h, act)
	list.add_child(c)
	if on:
		_show.call_deferred(c)


## Выбранная карточка не уезжает за край списка. Размеры известны только через кадр.
func _show(c: Control) -> void:
	await get_tree().process_frame
	if is_instance_valid(c) and is_instance_valid(_scroll) and _scroll.is_ancestor_of(c):
		_scroll.ensure_control_visible(c)


func _choose_item(id: String) -> void:
	item = id
	_just = ""
	_go()
	_build()


func _row(list: VBoxContainer, id: String, title: String, count: int) -> void:
	var have: int = Upgrades.level(main.state, id)
	var pips: Pips = Pips.new()
	pips.count = count
	pips.have = have
	pips.unit = _snug(11.0, 1.0)
	var next: Dictionary = Data.upgrades.next(main.state, id)
	var right: Control
	match Data.upgrades.barrier(main.state, id):
		"done":
			right = Style.chip("check", "готово", _fs(18), Style.DIM)
		"":
			right = Style.chip("up", Style.number(next["price"]), _fs(21), Style.WARM, true)
		"scrap":
			right = Style.chip("scrap", Style.number(next["price"]), _fs(20), Style.DIM)
		_:
			right = Style.chip("lock", "позже", _fs(18), Color(Style.DIM, 0.75))
	_card(list, id, id, title, pips, right, _choose_item.bind(id))


# --- Выбранное: что изменится и большая кнопка

func _detail(box: VBoxContainer) -> void:
	var p: PanelContainer = PanelContainer.new()
	var sb: StyleBoxFlat = Style.sheet(_fs(18), 1.0)
	sb.bg_color = Color(0.082, 0.110, 0.124)
	sb.border_color = Color(0.50, 0.43, 0.31, 0.75)
	sb.set_corner_radius_all(_fs(5))
	p.add_theme_stylebox_override("panel", sb)
	box.add_child(p)
	var v: VBoxContainer = VBoxContainer.new()
	v.add_theme_constant_override("separation", _fs(8))
	p.add_child(v)
	if branch == LOOK:
		_choices(v)
	elif item == AMMO:
		_ammo_detail(v)
	elif PARTS.has(item):
		_slot_detail(v)
	else:
		_upgrade(v)


func _head(v: VBoxContainer, icon: String, title: String, right: String = "") -> void:
	var h: HBoxContainer = HBoxContainer.new()
	h.add_theme_constant_override("separation", _fs(12))
	v.add_child(h)
	if icon != "":
		h.add_child(Icon.node(icon, _snug(30.0, 1.2), Style.WARM))
	_par(h, title, 24, Style.PALE, true).size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if right != "":
		_text(h, right, 17, Style.DIM)


func _upgrade(v: VBoxContainer) -> void:
	var have: int = Upgrades.level(main.state, item)
	var why: String = Data.upgrades.barrier(main.state, item)
	var next: Dictionary = Data.upgrades.next(main.state, item)
	var own: Dictionary = Data.upgrades.by_id.get(item, Data.upgrades.endless)
	var all: int = (own.get("levels", []) as Array).size()
	if why == "done":
		_head(v, item, own["name"], T.t("уровень %d из %d") % [have, all])
		_numbers(v, item, have)
		_state(v, "check", "Лучше уже не сделать")
		return
	_head(v, item, next["name"], T.t("уровень %d из %d") % [have + 1, all] if all > 0 else "")
	_par(v, next["text"], 19, Style.PALE)
	_numbers(v, item, have)
	match why:
		"":
			var fresh: bool = own.has("stats") and float(((own["stats"] as Dictionary).values()[0] as Array)[0]) == 0.0 and have == 0
			_main_button(v, T.t("Поставить за %s лома" if fresh else "Улучшить за %s лома") % Style.number(next["price"]), "up", buy.bind(item), not main.gear.busy())
		"scrap":
			_state(v, "scrap", T.t("Стоит %s, не хватает %s") % [Style.number(next["price"]), Style.number(int(next["price"]) - main.state.scrap)], main.state.scrap / float(next["price"]))
		"needs":
			_state(v, "lock", "Сначала собери винтовку")
		"after":
			var left: int = int(next["after"]) - Data.upgrades.total(main.state)
			_state(v, "lock", T.t("Откроется, когда поставишь ещё %d %s") % [left, Style.plural(left, "улучшение", "улучшения", "улучшений")])


## Главная кнопка верстака всегда покупает, поэтому сама молчит: звучит касса.
func _main_button(v: VBoxContainer, text: String, icon: String, act: Callable, on: bool = true) -> void:
	var b: Control = Style.big(text, icon, _snug(24.0, 1.2), "strong", act, on)
	Tap.sort(b.get_child(0) as Button, Tap.SILENT)
	b.custom_minimum_size.y = _tall()
	v.add_child(b)


func _tall() -> float:
	return _snug(52.0, 1.2)


## Вместо кнопки: почему сейчас нельзя. part: сколько лома уже накоплено, видно полоской.
func _state(v: VBoxContainer, icon: String, text: String, part: float = 0.0) -> void:
	var m: MarginContainer = MarginContainer.new()
	m.custom_minimum_size.y = _tall()
	v.add_child(m)
	var bar: ProgressBar = ProgressBar.new()
	bar.show_percentage = false
	bar.max_value = 1.0
	bar.step = 0.001
	bar.value = part
	bar.size_flags_vertical = Control.SIZE_FILL
	var under: StyleBoxFlat = Style.box("plain", _fs(20), "disabled")
	var over: StyleBoxFlat = under.duplicate()
	over.bg_color = Color(0.30, 0.235, 0.145)
	over.border_color = Color(0, 0, 0, 0)
	bar.add_theme_stylebox_override("background", under)
	bar.add_theme_stylebox_override("fill", over)
	m.add_child(bar)
	var pad: MarginContainer = MarginContainer.new()
	pad.add_theme_constant_override("margin_left", _fs(14))
	pad.add_theme_constant_override("margin_right", _fs(14))
	m.add_child(pad)
	var h: HBoxContainer = HBoxContainer.new()
	h.add_theme_constant_override("separation", _fs(10))
	pad.add_child(h)
	h.add_child(Icon.node(icon, _fs(22), Style.DIM))
	_par(h, text, 19, Style.PALE).size_flags_vertical = Control.SIZE_SHRINK_CENTER


## Числа таблицей: что было, стрелка, что станет.
func _numbers(v: VBoxContainer, id: String, have: int) -> void:
	if not Data.upgrades.by_id.has(id):
		return
	var g: GridContainer = GridContainer.new()
	g.columns = 4
	g.add_theme_constant_override("h_separation", _fs(12))
	g.add_theme_constant_override("v_separation", _fs(3))
	var rows: Dictionary = Data.upgrades.by_id[id]["stats"]
	for key: String in rows:
		if not LABELS.has(key):
			continue
		var row: Array = rows[key]
		var a: float = row[mini(have, row.size() - 1)]
		var b: float = row[mini(have + 1, row.size() - 1)]
		var last: bool = have >= row.size() - 1
		if is_equal_approx(a, b) and not last:
			continue
		var f: String = T.t(LABELS[key][1])
		if f.contains("%%"):
			a *= 100.0
			b *= 100.0
		_par(g, LABELS[key][0], 19, Style.DIM)
		_text(g, "" if last else T.dot(f % a), 19, Style.DIM).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		g.add_child(Control.new() if last else Icon.node("arrow", _fs(17), Style.DIM) as Control)
		_text(g, T.dot(f % b), 20, Style.WARM, true).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	if g.get_child_count() > 0:
		v.add_child(g)
	else:
		g.free()


## Тяжёлые патроны из лома: сильнее обычных, обычные бесконечны.
func _ammo(list: VBoxContainer) -> void:
	var price: int = Data.balance["rifle"]["heavy_price"]
	var can: bool = main.state.scrap >= price
	var note: Label = Style.label(_fs(17), Style.DIM)
	note.text = T.t("в запасе: %d") % main.state.heavy
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_card(list, AMMO, "ammo", "Тяжёлые патроны", note, Style.chip("up" if can else "scrap", Style.number(price), _fs(21), Style.WARM if can else Style.DIM, can), _choose_item.bind(AMMO))


func _ammo_detail(v: VBoxContainer) -> void:
	var cfg: Dictionary = Data.balance["rifle"]
	_head(v, "ammo", "Тяжёлые патроны", T.t("в запасе: %d") % main.state.heavy)
	_par(v, T.t("Урон ×%s, расходуются первыми. Обычные не кончаются") % T.dot(str(cfg["heavy_damage"])), 19, Style.PALE)
	if main.state.scrap < int(cfg["heavy_price"]):
		_state(v, "scrap", T.t("Стоит %s, не хватает %s") % [Style.number(cfg["heavy_price"]), Style.number(int(cfg["heavy_price"]) - main.state.scrap)], main.state.scrap / float(cfg["heavy_price"]))
		return
	_main_button(v, T.t("Сделать %d за %d лома") % [cfg["heavy_count"], cfg["heavy_price"]], "ammo", func() -> void:
		main.make_heavy()
		_build())


static func _big(s: String) -> String:
	return s.left(1).to_upper() + s.substr(1)


func _own_parts(id: String) -> Array[Dictionary]:
	var own: Array[Dictionary] = []
	for p: Dictionary in Data.upgrades.parts_for(id):
		if main.state.collection.has(p["id"]):
			own.append(p)
	return own


func _slots(list: VBoxContainer) -> void:
	var any: bool = false
	for s: Dictionary in Data.slots:
		var id: String = s["id"]
		if id.begins_with("h_") != (branch == "harpoon") or _own_parts(id).is_empty():
			continue
		if not any:
			any = true
			_text(list, "Сменные детали", 18, Style.DIM)
		var now: String = main.state.fitted.get(id, "")
		var note: Label = Style.label(_fs(17), Style.DIM)
		note.text = Data.finds_by_id[now]["name"] if now != "" else "Обычная"
		note.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		_card(list, id, PARTS[id], _big(T.t(s["name"]).get_slice(": ", 1)), note, null, _choose_item.bind(id))


func _slot_detail(v: VBoxContainer) -> void:
	var id: String = item
	for s: Dictionary in Data.slots:
		if s["id"] == id:
			_head(v, PARTS[id], _big(T.t(s["name"]).get_slice(": ", 1)), "сменная деталь")
	var now: String = main.state.fitted.get(id, "")
	for o: Dictionary in [{"id": "", "name": "Обычная", "text": "Без изменений"}] + _own_parts(id):
		var on: bool = o["id"] == now
		var h: HBoxContainer = HBoxContainer.new()
		h.add_theme_constant_override("separation", _fs(12))
		var w: VBoxContainer = VBoxContainer.new()
		w.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		w.add_theme_constant_override("separation", 0)
		h.add_child(w)
		_par(w, o["name"], 19, Style.WARM if on else Style.PALE, true)
		_par(w, o["text"], 17, Style.DIM)
		if on:
			h.add_child(Style.chip("check", "стоит", _fs(17), Style.WARM))
		v.add_child(Style.card(o["name"], _fs(18), "on" if on else "plain", h, func() -> void:
			Data.upgrades.fit(main.state, id, o["id"])
			main.refit()
			main.sound.play("seat", cam.global_position, -8.0)
			_build()))


# --- Отделка за монеты

## Место отделки: камера едет к нему, надето то, что куплено.
func choose(id: String) -> void:
	main.looks.all(main.state)
	slot = id
	pick = Data.decor.worn(main.state, id)


## Примерить: деталь меняется сразу, покупка отдельно.
func try_on(id: String) -> void:
	pick = id
	main.looks.put(slot, id)


func _pair(to: Container) -> GridContainer:
	var g: GridContainer = GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", _fs(7))
	g.add_theme_constant_override("v_separation", _fs(7))
	to.add_child(g)
	return g


## Кружок цвета материала. У вещей без отделки (кресло, картина) его нет.
func _swatch(s: Dictionary, o: Dictionary) -> Control:
	var id: String = ""
	if not o.is_empty():
		id = (o["map"] as Dictionary).values()[0] if o.has("map") else ""
	elif BASE.has(s["id"]):
		id = BASE[s["id"]]
	elif not (s["options"][0] as Dictionary).has("skin"):
		id = ((s["options"][0] as Dictionary).get("map", {"": ""}) as Dictionary).keys()[0]
	var d: Swatch = Swatch.new()
	d.full = Materials.DEFS.has(id.get_slice(":", 0))
	d.color = Color(Materials.DEFS[id.get_slice(":", 0)]["tint"]) if d.full else Style.DIM
	d.custom_minimum_size = Vector2.ONE * _snug(24.0, 1.2)
	d.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	d.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return d


func _looks(list: VBoxContainer) -> void:
	for g: Dictionary in Data.decor.groups:
		_text(list, g["name"], 18, Style.DIM)
		var grid: GridContainer = _pair(list)
		for s: Dictionary in g["slots"]:
			var id: String = s["id"]
			var on: bool = id == slot
			var now: Dictionary = Data.decor.option(id, Data.decor.worn(main.state, id))
			var h: HBoxContainer = HBoxContainer.new()
			h.add_theme_constant_override("separation", _fs(11))
			h.add_child(_swatch(s, now))
			var v: VBoxContainer = VBoxContainer.new()
			v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			v.add_theme_constant_override("separation", 0)
			h.add_child(v)
			for row: Array in [[s["name"], 19, Style.WARM if on else Style.PALE, true], [now.get("name", s["base"]), 16, Style.DIM, false]]:
				_text(v, row[0], row[1], row[2], row[3]).text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			var c: Control = Style.card(s["name"], _fs(18), "on" if on else "plain", h, func() -> void:
				choose(id)
				_go()
				_build())
			grid.add_child(c)
			if on:
				_show.call_deferred(c)


func _choices(v: VBoxContainer) -> void:
	var s: Dictionary = Data.decor.slots[slot]
	_head(v, "look", s["name"])
	if s["id"] in ["rifle", "stock"] and not main.rifle.have():
		_state(v, "lock", "Сначала собери винтовку")
		return
	var st: GameState = main.state
	var grid: GridContainer = _pair(v)
	for o: Dictionary in [{"id": "", "name": s["base"], "price": 0}] + (s["options"] as Array):
		var id: String = o["id"]
		var own: bool = Data.decor.owned(st, slot, id)
		var on: bool = id == pick
		var h: HBoxContainer = HBoxContainer.new()
		h.add_theme_constant_override("separation", _fs(10))
		h.add_child(_swatch(s, {} if id == "" else o))
		var l: Label = _par(h, o["name"], 18, Style.WARM if on else Style.PALE)
		l.add_theme_font_size_override("font_size", _snug(18.0, 1.1))
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		if Data.decor.worn(st, slot) == id:
			h.add_child(Icon.node("check", _fs(20), Style.WARM))
		elif not own:
			h.add_child(Style.chip("coin", Style.number(o["price"]), _snug(17.0, 1.1), Style.WARM if st.coins >= int(o["price"]) else Style.DIM))
		grid.add_child(Style.card(o["name"], _fs(17), "on" if on else "plain", h, func() -> void:
			try_on(id)
			if own and Data.decor.wear(st, slot, id):
				main.sound.play("seat", cam.global_position, -12.0)
			_build()))
	if Data.decor.owned(st, slot, pick):
		_state(v, "check", "Стоит на месте. Нажми на другую отделку, чтобы примерить")
		return
	var price: int = int(Data.decor.option(slot, pick)["price"])
	if st.coins >= price:
		_main_button(v, T.t("Поставить за %s") % Style.coins(price), "coin", buy_look)
	else:
		_state(v, "coin", T.t("Это только примерка. Не хватает %s") % Style.coins(price - st.coins), st.coins / float(price))


func buy_look() -> void:
	if not Data.decor.buy(main.state, slot, pick):
		return
	main.looks.put(slot, pick)
	Tap.play("cash")
	main.save()
	_build()


func buy(id: String) -> void:
	if main.gear.busy() or not Data.upgrades.buy(main.state, id):
		return
	_just = id
	item = id
	_go()
	main.refit()
	var v: Dictionary = _view(id, Upgrades.level(main.state, id))
	main.gear.assemble(id, Upgrades.level(main.state, id), _vec(v["from"]))
	Tap.play("cash")
	main.sound.play("whirr", cam.global_position, -16.0)
	main.bought(id)
	_build()


## Деталь встала на место.
func seated() -> void:
	if not visible:
		return
	main.player.jolt(0.35)
	main.sound.play("seat", cam.global_position - cam.global_basis.z, -3.0)
	_build()
	await get_tree().create_timer(1.1).timeout
	if visible and _just != "":
		_just = ""
		_build()


class Swatch extends Control:
	var color: Color
	var full: bool = true

	func _draw() -> void:
		var r: float = minf(size.x, size.y) * 0.44
		if full:
			draw_circle(size * 0.5, r, color, true, -1.0, true)
		draw_arc(size * 0.5, r, 0.0, TAU, 40, Color(Style.PALE, 0.55), maxf(1.0, r * 0.12), true)


## Уровни: полоски, купленные залиты.
class Pips extends Control:
	var count: int = 5
	var have: int = 0
	var unit: float = 10.0

	func _ready() -> void:
		custom_minimum_size = Vector2(unit * 2.3 * maxi(count, 1), unit * (0.85 if count > 0 else 1.7))
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		for i: int in count:
			var r: Rect2 = Rect2(unit * 2.3 * i, size.y * 0.5 - unit * 0.27, unit * 1.9, unit * 0.54)
			draw_rect(r, Style.WARM if i < have else Color(Style.DIM, 0.30))
		if count == 0:
			draw_string(Style.font(), Vector2(0, size.y - unit * 0.2), T.t("уровень %d") % have, HORIZONTAL_ALIGNMENT_LEFT, -1, roundi(unit * 1.55), Style.DIM)
