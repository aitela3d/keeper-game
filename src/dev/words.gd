extends Node
## Проверка второго языка. lang=en к любому прогону: каждый кадр смотрит надписи на экране и в конце печатает,
## что осталось по-русски. -- auto=words: обходит меню, журнал и верстак на двух языках и мерит, всё ли помещается.

var main: Node
var missed: Dictionary = {}
var _ru: RegEx = RegEx.create_from_string("[а-яА-ЯёЁ]")


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	tree_exiting.connect(func() -> void: print("по-русски осталось: ", "ничего" if missed.is_empty() else str(missed.keys())))


func _process(_delta: float) -> void:
	if T.english:
		scan(main.hud)


func scan(root: Node) -> void:
	for n: Node in root.find_children("*", "Control", true, false):
		if n.is_in_group("letters") or not (n is Label or n is Button):
			continue
		var shown: String = n.atr(n.get("text"))
		if shown != "Русский" and _ru.search(shown):
			missed[shown] = true
		if n is Button and (n as Button).tooltip_text != "" and _ru.search(n.atr((n as Button).tooltip_text)):
			missed[(n as Button).tooltip_text] = true


## Обрезанные надписи листа.
func cut(root: Node) -> Array[String]:
	var out: Array[String] = []
	for n: Node in root.find_children("*", "Control", true, false):
		if not (n is Label or n is Button) or not n.get("clip_text") or not (n as Control).is_visible_in_tree():
			continue
		var c: Control = n
		var s: String = n.atr(n.get("text"))
		if c.get_theme_font("font").get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, c.get_theme_font_size("font_size")).x > c.size.x + 1.0:
			out.append(s)
	return out


func walk() -> void:
	var st: GameState = main.state
	for f: Dictionary in Data.all_finds:
		st.collection[f["id"]] = {"count": 12, "best_kg": 1234.5, "best_condition": st.collection.size() % 4}
	for id: String in Data.creatures_by_id:
		st.creatures[id] = 7
	st.records["kg"] = 1234.5
	st.records["kg_id"] = "seine"
	st.records["shot_m"] = 143.0
	st.scrap = 1234567
	st.coins = 21
	var bad: int = 0
	# Без картинки окно крошечное, поэтому листы меряются в окне размером с экран ноутбука.
	if DisplayServer.get_name() == "headless":
		get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
		get_window().content_scale_aspect = Window.CONTENT_SCALE_ASPECT_IGNORE
		get_window().content_scale_size = Vector2i(2992, 1878)
	await get_tree().process_frame
	print("окно ", main.menu.size)
	for lang: String in ["ru", "en"]:
		for k: float in [1.0, 1.06, 1.5]:
			Settings.put("language", lang)
			Settings.put("text_size", k)
			var name_: String = "%s ×%.2f" % [lang, k]
			main.menu.open()
			for p: int in Menu.PAGES.size():
				main.menu._page = p
				main.menu._build()
				bad += await _look(main.menu, "%s меню %s" % [name_, Menu.PAGES[p]])
			main.menu._close()
			main.journal.open()
			for p: int in Journal.PAGES.size():
				main.journal.page = p
				main.journal._build()
				bad += await _look(main.journal, "%s журнал %s" % [name_, Journal.PAGES[p]])
			main.journal.close()
			main.use_bench()
			for b: Dictionary in Data.upgrades.branches + [{"id": Workbench.LOOK}]:
				main.bench.branch = b["id"]
				var rows: Array = Data.upgrades.items.filter(func(i: Dictionary) -> bool: return i["branch"] == b["id"]).map(func(i: Dictionary) -> String: return i["id"])
				if b["id"] == Workbench.LOOK:
					rows = Data.decor.slots.keys()
				for id: String in rows:
					if b["id"] == Workbench.LOOK:
						main.bench.choose(id)
					else:
						main.bench.item = id
					main.bench._build()
					bad += await _look(main.bench, "%s верстак %s" % [name_, id])
			main.bench.close()
	print("не помещается листов: %d" % bad)
	get_tree().quit()


## Какая надпись раздвигает лист.
func _widest(n: Node) -> String:
	var best: float = 0.0
	var out: String = ""
	for c: Node in n.find_children("*", "Control", true, false):
		if not (c is Label or c is Button):
			continue
		var row: Control = c.get_parent() if c.get_parent() is HBoxContainer else c
		if row.get_combined_minimum_size().x > best:
			best = row.get_combined_minimum_size().x
			out = str(c.get("text"))
	return "%s (%d)" % [out, best]


func _look(page: Control, what: String) -> int:
	for i: int in 2:
		await get_tree().process_frame
	if T.english:
		scan(page)
	var p: Control = page._panel
	var r: Vector2 = p.get_combined_minimum_size().max(p.size)
	var room: Vector2 = page.size
	if page is Workbench:
		room = p.custom_minimum_size + Vector2.ONE
	var long: Array[String] = cut(page)
	if not long.is_empty():
		print("   обрезано, %s: %s" % [what, long])
	if r.x > room.x + 1.0 or r.y > room.y + 1.0:
		print("   не помещается, %s: %s в %s, шире всех: %s" % [what, r, room, _widest(p)])
		return 1
	return 0
