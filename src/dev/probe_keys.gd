extends "res://src/dev/probe.gd"
## Вторая проверка настоящего запуска: комнаты, прибор, винтовка, верстак, журнал, настройки. Только клавиши и мышь.

var bad: int = 0


func _ok(what: String, good: bool, more: Variant = "") -> void:
	if not good:
		bad += 1
	print("%s %s %s" % ["да " if good else "НЕТ", what, more])


func _face(at: Vector3) -> void:
	var to: Vector3 = at - main.player.cam.global_position
	main.player.yaw = atan2(-to.x, -to.z)
	main.player.pitch = atan2(to.y, Vector2(to.x, to.z).length())


func _mouse(at: Vector2, down: int, which: MouseButton = MOUSE_BUTTON_LEFT) -> void:
	if down < 0:
		var m: InputEventMouseMotion = InputEventMouseMotion.new()
		m.position = at
		m.global_position = at
		Input.parse_input_event(m)
		return
	var e: InputEventMouseButton = InputEventMouseButton.new()
	e.button_index = which
	e.pressed = down == 1
	e.position = at
	e.global_position = at
	Input.parse_input_event(e)


func _click(at: Vector2) -> void:
	_mouse(at, -1)
	await _wait(0.06)
	_mouse(at, 1)
	await _wait(0.06)
	_mouse(at, 0)
	await _wait(0.12)


## Видимая кнопка, чья надпись начинается с text.
func _find(root: Node, text: String) -> Button:
	for b: Node in root.find_children("*", "Button", true, false):
		var says: String = (b as Button).text if (b as Button).text != "" else str(b.get_meta("say", ""))
		if (b as Button).is_visible_in_tree() and says.begins_with(text) and not b.is_queued_for_deletion():
			return b as Button
	return null


func _press(root: Node, text: String) -> bool:
	var b: Button = _find(root, text)
	if b == null:
		_ok("кнопка «%s»" % text, false, "не найдена")
		return false
	var p: Node = b.get_parent()
	while p and not p is ScrollContainer:
		p = p.get_parent()
	if p:
		(p as ScrollContainer).ensure_control_visible(b)
		await _wait(0.1)
	await _click(b.get_global_rect().get_center())
	return true


func _fits(what: String, panel: Control) -> void:
	var r: Rect2 = panel.get_global_rect()
	var v: Rect2 = get_viewport().get_visible_rect()
	_ok("помещается на экран: %s" % what, v.grow(1.0).encloses(r), "%s в %s" % [r.size, v.size])


## Встать на лестнице у двери, подождать её и войти клавишей W.
func _enter(at: Vector3, yaw: float, id: String) -> void:
	main.player.place(at, yaw)
	await _wait(1.4)
	await _key(KEY_W, 0.8)
	await _wait(0.3)
	_ok("вошёл в дверь: %s" % id, main.space == id, main.player.global_position)


## keys: всё, keys1: комнаты, верстак и винтовка, keys2: журнал и настройки, keys3: удаление прогресса.
func _run() -> void:
	var part: String = OS.get_environment("SMOTRITEL_PROBE").trim_prefix("keys")
	await _wait(1.0)
	if part == "3":
		await _wipe()
		return
	if part == "3after":
		await _wiped()
		print("ИТОГ: не прошло %d" % bad)
		main._quit()
		return
	if part != "2":
		await _rooms()
	if part != "1":
		await _pages()
	print("ИТОГ: не прошло %d" % bad)
	main._quit()


func _rooms() -> void:
	var st: GameState = main.state
	st.scrap = 400000
	st.coins = 3000
	# Винтовка открывается не сразу: сначала дешёвые улучшения гарпуна и маяка.
	var ids: Array = Data.upgrades.items.map(func(i: Dictionary) -> String: return i["id"])
	for turn: int in 40:
		if Data.upgrades.barrier(st, "rifle.barrel") == "":
			break
		for id: String in ids:
			if not id.begins_with("rifle") and Data.upgrades.barrier(st, "rifle.barrel") != "":
				Data.upgrades.buy(st, id)
	main.refit()
	print("куплено до винтовки: %d, преграда «%s»" % [Data.upgrades.total(st), Data.upgrades.barrier(st, "rifle.barrel")])
	# --- Прибор вахты
	main.clock.minutes = main.clock.phase_start("dusk") + 0.2
	await _wait(0.5)
	await _enter(Vector3(-1.5, 20.65, 0.0), PI * 0.5, "card")
	await _snap("k_card")
	var to: Vector3 = main.watch.spot()
	main.player.place(Vector3(to.x, main.player.global_position.y, to.z) + (main.rooms.card.global_position - to).normalized() * Vector3(1, 0, 1) * 0.95, 0.0)
	await _wait(0.3)
	_face(to)
	await _wait(0.5)
	_ok("в комнате с видеокартой", main.space == "card", main.space)
	_ok("прибор зовёт", main.watch.due)
	await _snap("k_watch")
	var c0: int = st.coins
	await _key(KEY_E)
	await _wait(0.4)
	_ok("E: вахта принята", st.watches == 1 and st.coins > c0, "монет +%d" % (st.coins - c0))
	await _key(KEY_E)
	await _wait(0.3)
	_ok("второй раз не засчитывается", st.watches == 1)
	# --- Верстак
	await _enter(Vector3(0.0, 8.05, -1.4), 0.0, "shop")
	main.player.place(Rooms.SHOP_AT + Vector3(-0.25, 0.05, 0.1), 0.0)
	await _wait(0.4)
	_face(Rooms.SHOP_AT + Vector3(-0.25, 0.95, -1.10))
	await _wait(0.4)
	await _key(KEY_E)
	await _wait(1.0)
	_ok("E: верстак открыт", main.bench.visible, main.space)
	_fits("верстак", main.bench._panel)
	await _press(main.bench, "Винтовка")
	await _wait(0.4)
	var open_first: bool = await _press(main.bench, "Поставить за")
	await _wait(2.6)
	_ok("винтовка куплена мышью", open_first and main.rifle.have(), "лом %d" % st.scrap)
	await _snap("k_bench")
	await _press(main.bench, "Отделка")
	await _wait(0.6)
	var worn: Dictionary = st.to_dict().duplicate(true)
	var c1: int = st.coins
	var s: Dictionary = Data.decor.groups[0]["slots"][0]
	await _press(main.bench, s["name"])
	await _wait(0.4)
	var o: Dictionary = s["options"][0]
	await _press(main.bench, o["name"])
	await _wait(0.5)
	_ok("примерка ничего не стоит", st.coins == c1 and Data.decor.worn(st, s["id"]) == "")
	await _snap("k_look")
	await _press(main.bench, "Поставить за")
	await _wait(0.5)
	_ok("отделка куплена", Data.decor.worn(st, s["id"]) == o["id"] and st.coins == c1 - int(o["price"]), "%s, монет %d" % [o["name"], st.coins])
	await _press(main.bench, s["base"])
	await _wait(0.3)
	_ok("прежний вид вернулся бесплатно", Data.decor.worn(st, s["id"]) == "" and st.coins == c1 - int(o["price"]))
	await _key(KEY_E)
	await _wait(0.5)
	_ok("E: верстак закрыт", not main.bench.visible and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED)
	# --- Винтовка на галерее
	main.player.place(Vector3(-0.9, 24.05, -2.9), 0.2)
	await _wait(0.8)
	await _key(KEY_Q)
	await _wait(1.6)
	_ok("Q: винтовка в деле", main.rifle.out and main.rifle.active())
	var mid: Vector2 = get_viewport().get_visible_rect().size * 0.5
	_mouse(mid, 1, MOUSE_BUTTON_RIGHT)
	await _wait(1.0)
	_ok("правая кнопка приближает", main.rifle.zoom_times() > 1.2, "×%.2f" % main.rifle.zoom_times())
	await _snap("k_rifle")
	var n0: int = main.rifle.rounds
	_mouse(mid, 1)
	await _wait(0.1)
	_mouse(mid, 0)
	await _wait(0.3)
	_ok("левая стреляет", main.rifle.rounds == n0 - 1, "патронов %d из %d" % [main.rifle.rounds, n0])
	_mouse(mid, 0, MOUSE_BUTTON_RIGHT)
	await _wait(3.0)
	await _key(KEY_R)
	await _wait(0.2)
	_ok("R: перезарядка пошла", main.rifle.reloading > 0.0)
	await _wait(5.0)
	_ok("магазин полон", main.rifle.rounds == n0)
	await _key(KEY_Q)
	await _wait(0.5)
	_ok("Q: винтовка убрана", not main.rifle.out)


func _pages() -> void:
	# --- Журнал
	await _key(KEY_TAB)
	await _wait(0.6)
	_ok("Tab: журнал открыт", main.journal.visible)
	for page: String in ["Чудища", "Достижения", "Рекорды", "Находки"]:
		await _press(main.journal, page)
		await _wait(0.2)
		_ok("страница «%s»" % page, Journal.PAGES[main.journal.page] == page)
	_fits("журнал", main.journal._panel)
	await _key(KEY_TAB)
	await _wait(0.4)
	_ok("подсказки вернулись", main.hud.visible)
	_ok("Tab: журнал закрыт", not main.journal.visible and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED)
	# --- Настройки
	await _key(KEY_ESCAPE)
	await _wait(0.6)
	_ok("Esc: пауза", main.menu.visible and get_tree().paused)
	await get_tree().create_timer(4.6).timeout
	_ok("меню отдыхает без движения", Engine.max_fps == 10, Engine.max_fps)
	var nudge: InputEventMouseMotion = InputEventMouseMotion.new()
	nudge.position = get_viewport().get_mouse_position() + Vector2(3, 0)
	nudge.relative = Vector2(3, 0)
	Input.parse_input_event(nudge)
	await get_tree().create_timer(0.3).timeout
	_ok("движение мыши будит меню", Engine.max_fps == int(Settings.values["fps"]), Engine.max_fps)
	await _press(main.menu, "Управление")
	await _wait(0.3)
	await _press(main.menu, "E")
	await _wait(0.3)
	await _key(KEY_F)
	await _wait(0.4)
	_ok("действие переназначено на F", Settings.keys["use"] == KEY_F, Settings.key_name("use"))
	await _press(main.menu, "Q")
	await _wait(0.3)
	await _key(KEY_R)
	await _wait(0.4)
	_ok("занятая клавиша меняется местами", Settings.keys["rifle"] == KEY_R and Settings.keys["reload"] == KEY_Q)
	_fits("управление", main.menu._panel)
	await _key(KEY_ESCAPE)
	await _wait(0.5)
	_ok("Esc: игра продолжается", not main.menu.visible and not get_tree().paused)
	main.player.place(Vector3(-0.9, 24.05, -2.9), -0.4)
	await _wait(0.4)
	await _key(KEY_E)
	await _wait(0.3)
	_ok("старая E молчит", not main.at_gun)
	await _key(KEY_F)
	await _wait(0.6)
	_ok("F: у пушки", main.at_gun)
	await _key(KEY_F)
	await _wait(0.5)
	_ok("F: отошёл", not main.at_gun)
	await _key(KEY_ESCAPE)
	await _wait(0.6)
	await _press(main.menu, "Управление")
	await _wait(0.3)
	await _press(main.menu, "Вернуть исходные клавиши")
	await _wait(0.4)
	_ok("клавиши вернулись", Settings.keys["use"] == KEY_E and Settings.keys["rifle"] == KEY_Q)
	# --- Язык меняется на ходу и запоминается
	await _press(main.menu, "Игра")
	await _wait(0.3)
	Settings.put("language", "en")
	main.menu._build()
	await _wait(0.3)
	_ok("английский включился", main.menu._box.get_child(0).atr("Смотритель") == "Keeper" and T.t("Лебёдка") == "Winch")
	var cfg: ConfigFile = ConfigFile.new()
	cfg.load(SaveStore.place("settings.cfg"))
	_ok("язык записан", cfg.get_value("settings", "language", "") == "en")
	await _snap("k_menu_en")
	Settings.put("language", "ru")
	main.menu._build()
	await _wait(0.2)
	_ok("русский вернулся", main.menu._box.get_child(0).atr("Смотритель") == "Смотритель" and T.t("Лебёдка") == "Лебёдка")
	for k: float in [0.8, 1.5]:
		Settings.put("text_size", k)
		for page: String in Menu.PAGES:
			await _press(main.menu, page)
			await _wait(0.3)
			_fits("меню «%s», текст ×%.1f" % [page, k], main.menu._panel)
			if k > 1.0:
				await _snap("k_menu_%d" % Menu.PAGES.find(page))
	await _key(KEY_ESCAPE)
	await _wait(0.4)
	await _key(KEY_TAB)
	await _wait(0.5)
	_fits("журнал, крупный текст", main.journal._panel)
	await _snap("k_journal_big")
	await _key(KEY_TAB)
	await _wait(0.3)
	await _enter(Vector3(0.0, 8.05, -1.4), 0.0, "shop")
	main.player.place(Rooms.SHOP_AT + Vector3(-0.25, 0.05, 0.1), 0.0)
	await _wait(0.4)
	_face(Rooms.SHOP_AT + Vector3(-0.25, 0.95, -1.10))
	await _wait(0.3)
	await _key(KEY_E)
	await _wait(0.8)
	_fits("верстак, крупный текст", main.bench._panel)
	await _snap("k_bench_big")
	await _key(KEY_E)
	Settings.put("text_size", 1.0)
	await _wait(0.2)


func _type(text: String) -> void:
	for i: int in text.length():
		for down: bool in [true, false]:
			var e: InputEventKey = InputEventKey.new()
			e.unicode = text.unicode_at(i) if down else 0
			e.keycode = KEY_UNKNOWN
			e.pressed = down
			Input.parse_input_event(e)
		await _wait(0.04)


## Удаление прогресса мышью и клавишами. После него игра начинается заново и проверка продолжается в _wiped.
func _wipe() -> void:
	var st: GameState = main.state
	st.scrap = 777
	st.coins = 55
	st.records["catches"] = 12
	st.tell("gun")
	st.upgrades = {"harpoon.barrel": 2, "harpoon.sight": 1}
	for f: Dictionary in Data.finds.slice(0, 12):
		st.collection[f["id"]] = {"count": 1, "best_kg": 9.0, "best_condition": 1}
	Settings.put("vol_music", 0.33)
	main.refit()
	main.save(true)
	await _snap("k_before_wipe")
	await _key(KEY_ESCAPE)
	await _wait(0.6)
	await _press(main.menu, "Прогресс")
	await _wait(0.4)
	_fits("прогресс", main.menu._panel)
	await _snap("k_progress")
	await _press(main.menu, "Удалить прогресс")
	await _wait(0.4)
	_ok("сначала вопрос", main.menu._sure and main.state == st)
	await _snap("k_ask")
	await _press(main.menu, "Удалить прогресс")
	await _type("удали")
	await _press(main.menu, "Удалить прогресс")
	await _key(KEY_ENTER)
	await _wait(0.3)
	_ok("без нужного слова ничего не удаляется", main.menu._sure and st.scrap == 777 and FileAccess.file_exists(SaveStore.place("save.json")), main.menu._word.text)
	await _key(KEY_ESCAPE)
	await _wait(0.4)
	_ok("Esc: передумал, меню открыто", not main.menu._sure and main.menu.visible)
	await _press(main.menu, "Удалить прогресс")
	await _wait(0.3)
	await _type("Удалить")
	await _wait(0.2)
	await _snap("k_ask_ready")
	OS.set_environment("SMOTRITEL_PROBE", "keys3after")
	print("%.1f с: удаляю, не прошло %d, память %d МБ" % [Time.get_ticks_msec() / 1000.0, bad, OS.get_static_memory_usage() / 1048576])
	await _press(main.menu, "Удалить прогресс")


func _wiped() -> void:
	var st: GameState = main.state
	_ok("игра с нуля", st.scrap == 0 and st.coins == 0 and st.collection.is_empty() and st.upgrades.is_empty() and st.told.is_empty() and int(st.records["catches"]) == 0)
	_ok("настройки остались", is_equal_approx(Settings.num("vol_music"), 0.33))
	_ok("игра идёт", not get_tree().paused and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and not main.menu.visible)
	_ok("звук без лишних эффектов", AudioServer.get_bus_effect_count(0) == 1 and AudioServer.get_bus_effect_count(AudioServer.get_bus_index("Ambient")) == 1)
	var root: String = SaveStore.place("backup")
	var kept: PackedStringArray = DirAccess.get_directories_at(root)
	_ok("прежняя игра в копии", kept.size() == 1 and int(SaveStore.new(root.path_join(kept[0]).path_join("save.json"), 3).read().get("scrap", 0)) == 777, kept)
	main.save(true)
	var now: Dictionary = main.store.read()
	_ok("пишется новая игра", int(now["scrap"]) == 0 and not FileAccess.file_exists(SaveStore.place("save.json.2")))
	var at: Vector3 = main.player.global_position
	await _key(KEY_W, 0.6)
	_ok("можно ходить", main.player.global_position.distance_to(at) > 0.3)
	print("после удаления: память %d МБ, узлов без сцены %d" % [OS.get_static_memory_usage() / 1048576, Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)])
	await _snap("k_after_wipe")
	main.player.place(Vector3(-0.9, 24.05, -2.9), -0.4)
	await _wait(0.4)
	await _key(KEY_E)
	await _wait(0.6)
	_ok("у пушки, подсказка снова появилась", main.at_gun and main.hud._hint_left > 0.0)
	await _key(KEY_E)
	await _wait(0.3)
	await _key(KEY_E)
	await _wait(0.3)
	_ok("второй раз подсказки нет", main.at_gun and main.hud._hint_left <= 0.0)
