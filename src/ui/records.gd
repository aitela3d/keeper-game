class_name Records
extends RefCounted
## Статистика игрока: ранг с полоской и плитки с числами. Общая для журнала и раздела «Прогресс» в настройках.


## Ранг, полоска до следующего и пояснение.
static func rank(to: Node, s: GameState, page: Control) -> void:
	var xp: int = Data.deeds.xp(s)
	var n: int = Data.deeds.rank(xp)
	var from: int = Data.deeds.need(n)
	var next: int = Data.deeds.need(n + 1)
	_text(to, page, T.t("%d-й ранг: %s") % [n, Data.deeds.rank_name(n)], 26, Style.WARM, true)
	var bar: ProgressBar = ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size.y = Style.px(page, 9)
	bar.max_value = 1.0
	bar.step = 0.001
	bar.value = float(xp - from) / float(maxi(next - from, 1))
	var under: StyleBoxFlat = StyleBoxFlat.new()
	under.bg_color = Color(Style.DIM, 0.25)
	under.set_corner_radius_all(Style.px(page, 5))
	var over: StyleBoxFlat = under.duplicate()
	over.bg_color = Style.WARM
	bar.add_theme_stylebox_override("background", under)
	bar.add_theme_stylebox_override("fill", over)
	to.add_child(bar)
	_text(to, page, T.t("До следующего ранга: %s опыта. Опыт дают улов, новые находки, чудища, улучшения и вахты") % Style.number(next - xp), 17, Style.DIM)


## Плитки: значок, число крупно, под ним что это. all: полный список, иначе только главное.
static func tiles(to: Node, s: GameState, page: Control, columns: int) -> void:
	var g: GridContainer = GridContainer.new()
	g.columns = columns
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g.add_theme_constant_override("h_separation", Style.px(page, 8))
	g.add_theme_constant_override("v_separation", Style.px(page, 8))
	to.add_child(g)
	for r: Array in rows(s):
		var p: PanelContainer = PanelContainer.new()
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var sb: StyleBoxFlat = StyleBoxFlat.new()
		sb.bg_color = Color(0.105, 0.138, 0.155, 0.75)
		sb.set_corner_radius_all(Style.px(page, 5))
		sb.set_content_margin_all(Style.px(page, 10))
		p.add_theme_stylebox_override("panel", sb)
		g.add_child(p)
		var h: HBoxContainer = HBoxContainer.new()
		h.add_theme_constant_override("separation", Style.px(page, 12))
		p.add_child(h)
		h.add_child(Icon.node(r[0], Style.px(page, 26), Style.WARM))
		var v: VBoxContainer = VBoxContainer.new()
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		v.add_theme_constant_override("separation", 0)
		h.add_child(v)
		_text(v, page, r[2], 20, Style.PALE, true)
		_text(v, page, r[1], 16, Style.DIM)


## [значок, что это, сколько]
static func rows(s: GameState) -> Array:
	var heavy: String = "пока пусто"
	if float(s.records["kg"]) > 0.0 and Data.finds_by_id.has(s.records["kg_id"]):
		heavy = "%s, %s" % [T.t(Data.finds_by_id[s.records["kg_id"]]["name"]), Style.kilos(s.records["kg"])]
	var night: int = int(s.stat("best_night"))
	return [
		["clock", "Время на маяке", time(s.played_seconds)],
		["wrench", "Поставлено улучшений", T.t("%d из %d") % [Data.upgrades.total(s), Data.upgrades.count_all()]],
		["finds", "Разных находок", T.t("%d из %d") % [s.collection.size(), Data.all_finds.size()]],
		["beasts", "Разных чудищ прогнано", T.t("%d из %d") % [s.creatures.size(), Data.creatures_by_id.size()]],
		["deeds", "Достижений", T.t("%d из %d") % [s.achievements.size(), Data.deeds.list.size()]],
		["bell", "Принято вахт", Style.number(s.watches)],
		["fishing", "Поднято из воды", Style.number(s.records["catches"])],
		["scrap", "Собрано лома за всё время", Style.number(s.stat("scrap"))],
		["weight", "Самая тяжёлая добыча", heavy],
		["harpoon.sight", "Самый дальний выстрел", T.t("%d м") % roundi(s.longest())],
		["look", "Самая редкая находка", rarest(s)],
		["light", "Больше всего за одну ночь", "%s %s" % [Style.number(night), Style.plural(night, "находка", "находки", "находок")]],
	]


static func rarest(s: GameState) -> String:
	var best: String = "пока пусто"
	var w: float = INF
	for id: String in s.collection:
		if Data.finds_by_id.has(id) and float(Data.finds_by_id[id]["weight"]) < w and Data.finds_by_id[id]["group"] != "story":
			w = Data.finds_by_id[id]["weight"]
			best = Data.finds_by_id[id]["name"]
	return best


static func time(sec: float) -> String:
	var m: int = int(sec / 60.0)
	return T.t("%d ч %d мин") % [m / 60, m % 60]


static func _text(to: Node, page: Control, text: String, fs: float, color: Color, bold: bool = false) -> void:
	var l: Label = Style.label(Style.px(page, fs), color, bold)
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	to.add_child(l)
