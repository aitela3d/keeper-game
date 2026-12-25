extends SceneTree
## Проверка правил без графики: godot --headless -s tests/run_tests.gd

var _fails: int = 0
var _count: int = 0
## Данные игры: без графики общий узел ещё не создан, поэтому берём свой.
var _data: Node = load("res://src/core/data.gd").new()


func check(ok: bool, what: String) -> void:
	_count += 1
	if not ok:
		_fails += 1
		printerr("ОШИБКА: ", what)


func _init() -> void:
	var bal: Dictionary = _json("res://data/balance.json")
	var finds: Array[Dictionary] = []
	for f: Dictionary in _json("res://data/finds.json")["finds"]:
		finds.append(f)
	_test_clock(bal["day"])
	_test_weather(bal["weather"])
	_test_finds(finds, bal)
	_test_drift(bal)
	_test_state(finds, bal)
	_test_upgrades(finds)
	_test_fight(bal)
	_test_creatures(bal)
	_test_save()
	_test_models()
	_test_steal()
	_test_nets(bal)
	_test_events(bal)
	_test_watch(bal)
	_test_deeds()
	_test_tally()
	_test_reach()
	_test_decor()
	_data.free()
	print("проверок %d, ошибок %d" % [_count, _fails])
	quit(1 if _fails > 0 else 0)


func _json(path: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(path))


func _rng(s: int) -> RandomNumberGenerator:
	var r: RandomNumberGenerator = RandomNumberGenerator.new()
	r.seed = s
	return r


## Состояние, в котором выполнено ровно то, что просит достижение.
func _satisfy(d: Dictionary) -> GameState:
	var s: GameState = GameState.new()
	for key: String in d["need"]:
		var n: int = ceili(float(d["need"][key]))
		var a: String = key.get_slice(":", 0)
		var b: String = key.get_slice(":", 1) if key.contains(":") else ""
		match a:
			"catches": s.records["catches"] = n
			"record": s.records[b] = float(n)
			"watches": s.watches = n
			"stat": s.stats[b] = float(n)
			"looks":
				for i: int in n:
					s.looks.append("x%d" % i)
			"events":
				for i: int in n:
					s.events["x%d" % i] = 1
			"story": s.story[b] = n
			"set":
				var kinds: Dictionary = {}
				for i: int in n:
					kinds["x%d" % i] = 1
				s.stats[b] = kinds
			"kinds":
				for f: Dictionary in _data.all_finds:
					if (b == "" or f["group"] == b) and s.collection.size() < n:
						s.collection[f["id"]] = {"count": 1, "best_kg": 1.0, "best_condition": 1}
			"beasts":
				for id: String in _data.creatures_by_id:
					if b == "" or _data.creatures_by_id[id]["time"] == b:
						s.creatures[id] = n if b == "" else 1
			"bought", "branch":
				var left: int = n
				for it: Dictionary in _data.upgrades.items:
					if b == "" or it["branch"] == b:
						s.upgrades[it["id"]] = mini(left, (it["levels"] as Array).size())
						left -= int(s.upgrades[it["id"]])
	return s


## Достижения и ранги: шестьдесят, все выполнимы, платят один раз, прошлый прогресс не пропадает.
func _test_deeds() -> void:
	var deeds: Deeds = _data.deeds
	check(deeds.list.size() == 60 and deeds.groups.size() == 6, "достижений 60 в шести группах")
	var seen: Dictionary = {}
	var code: String = ""
	for dir: String in ["res://src", "res://src/core", "res://src/world", "res://docs/secret/src"]:
		for f: String in DirAccess.get_files_at(dir):
			if f.ends_with(".gd") and f != "deeds.gd":
				code += FileAccess.get_file_as_string(dir + "/" + f)
	for d: Dictionary in deeds.list:
		check(not seen.has(d["id"]) and deeds.groups.has(d["group"]) and int(d["coins"]) > 0 and d["name"] != "" and d["text"] != "", "достижение %s описано" % d["id"])
		seen[d["id"]] = true
		check(deeds.progress(GameState.new(), d) < 1.0, "%s не дают даром" % d["id"])
		var s: GameState = _satisfy(d)
		check(deeds.progress(s, d) >= 1.0, "%s выполнимо" % d["id"])
		var before: int = s.coins
		var news: Array[Dictionary] = deeds.settle(s)
		check(news.any(func(n: Dictionary) -> bool: return n["name"] == d["name"]) and s.coins > before, "%s выдано" % d["id"])
		check(deeds.settle(s).is_empty(), "%s второй раз не платит" % d["id"])
		for key: String in d["need"]:
			if key.begins_with("stat:") or key.begins_with("set:"):
				check(code.contains('"%s"' % key.get_slice(":", 1)) or key in ["stat:gun_kills", "stat:rifle_kills"], "счётчик %s кто-то ведёт" % key)
	check((deeds.ranks["names"] as Array).size() == 20 and (deeds.ranks["from"] as Array).size() == 20 and (deeds.ranks["coins"] as Array).size() == 20, "двадцать рангов")
	var last: int = 0
	for xp: int in range(0, 200000, 50):
		var n: int = deeds.rank(xp)
		check(n == last or n == last + 1 or last == 0, "ранги идут по одному")
		check(deeds.need(n) <= xp and xp < deeds.need(n + 1), "порог ранга %d" % n)
		last = n
	check(last > 40 and deeds.rank_name(21) != deeds.rank_name(22) and deeds.rank_coins(60) > 0, "после двадцатого ранги не кончаются")
	# Старое сохранение без рангов получает всё, что уже заработано.
	var old: GameState = GameState.from_dict({"scrap": 500, "records": {"catches": 400, "kg": 60.0, "shot_m": 80.0}, "upgrades": {"harpoon.barrel": 3, "light.lamp": 2}, "creatures": {"d1": 9}, "watches": 4})
	var got: Array[Dictionary] = deeds.settle(old)
	check(got.size() > 5 and old.coins > 0 and int(old.stat("rank")) == deeds.rank(deeds.xp(old)) and int(old.stat("rank")) > 3, "старое сохранение догоняет ранг")
	var back: GameState = GameState.from_dict(JSON.parse_string(JSON.stringify(old.to_dict())))
	check(deeds.settle(back).is_empty() and back.coins == old.coins and back.achievements.size() == old.achievements.size(), "ранги и достижения переживают сохранение")


## Всё, что просят достижения и показывает статистика, в игре действительно бывает.
func _test_reach() -> void:
	var bal: Dictionary = _data.balance
	var top: GameState = GameState.new()
	for it: Dictionary in _data.upgrades.items:
		top.upgrades[it["id"]] = (it["levels"] as Array).size()
	var st: Dictionary = _data.upgrades.stats(top)
	var goal: Callable = func(key: String) -> float:
		var most: float = 0.0
		for d: Dictionary in _data.deeds.list:
			most = maxf(most, float(d["need"].get(key, 0.0)))
		return most
	var t: FindsTable = FindsTable.new(_data.finds, bal["conditions"], _rng(3), 1.0)
	var heavy: float = 0.0
	var fish: float = 0.0
	for f: Dictionary in _data.finds:
		if str(f["group"]) == "story":
			continue
		var src: String = str(f.get("src", "drift"))
		check(["dawn", "day", "dusk", "night"].any(func(p: String) -> bool: return t.fits(f, src, p, st)), "находка %s приплывает" % f["id"])
		if src == "rod":
			fish = maxf(fish, minf(float(f["kg"][1]), float(st["fish_kg"])))
		else:
			heavy = maxf(heavy, minf(float(f["kg"][1]), float(st["max_kg"])))
	check(heavy >= goal.call("stat:gun_kg") * 1.3 and fish >= goal.call("stat:fish_kg") * 1.3, "тяжёлая добыча бывает: %.0f и %.0f кг" % [heavy, fish])
	# Вещь видна целиком, пока не дошла до края. Орудие стоит на 27 метров выше воды.
	var edge: float = Vector2(float(bal["drift"]["life_radius"]) - 14.0, 27.0).length()
	check(minf(edge, float(st["range"])) > goal.call("record:shot_m") + 8.0, "дальний выстрел гарпуном возможен: до %.0f м" % edge)
	var near: int = 0
	for c: Dictionary in _data.creatures_by_id.values():
		near += int(Vector2(float(c["max_radius"]), 24.0).length() >= goal.call("stat:rifle_m"))
	check(near >= 3 and float(bal["rifle"]["range"]) > goal.call("stat:rifle_m"), "на дальний выстрел из винтовки подходят чудища: %d" % near)
	check((bal["weather"]["types"] as Dictionary).size() >= goal.call("set:watch_in"), "погод хватает")
	check((_data.events["events"] as Array).size() + _data.secret_events.size() >= goal.call("events"), "редких событий хватает")
	for g: String in ["cargo", "fish", "strange"]:
		check(_data.finds.filter(func(f: Dictionary) -> bool: return str(f["group"]) == g).size() >= goal.call("kinds:" + g), "находок группы %s хватает" % g)
	for w: String in ["day", "night"]:
		check(_data.creatures.filter(func(c: Dictionary) -> bool: return str(c["time"]) == w).size() == int(goal.call("beasts:" + w)), "чудищ хватает: " + w)
	check(_data.upgrades.total(top) == int(goal.call("bought")) and _data.upgrades.count_all() == int(goal.call("bought")), "улучшений хватает")
	for b: String in ["harpoon", "light"]:
		check(int(_data.deeds.value(top, "branch:" + b)) == int(goal.call("branch:" + b)), "ветка %s собирается целиком" % b)


## Счётчики: серия, ночь, лампа, вахты.
func _test_tally() -> void:
	var s: GameState = GameState.new()
	var t: Tally = Tally.new(s)
	for hits: Array in [[1, 5], [0, 1], [1, 3]]:
		for i: int in hits[1]:
			t.shot()
			if hits[0] == 1:
				t.hit()
	check(s.stat("streak") == 5.0 and s.stat("shots") == 9.0 and s.stat("hits") == 8.0, "серия попаданий: %s" % s.stat("streak"))
	t.hit()
	check(s.stat("hits") == 8.0, "одно попадание на выстрел")
	var roll: Dictionary = {"id": "a", "kg": 12.0, "condition": 3}
	for i: int in 4:
		t.caught(roll, true, 1, "fog")
	t.caught({"id": "b", "kg": 3.0, "condition": 0}, true, 2, "clear")
	check(s.stat("same") == 4.0 and s.stat("mint") == 4.0 and s.stat("in_fog") == 4.0 and s.stat("gun_kg") == 12.0, "одинаковое подряд и туман")
	check(s.stat("best_night") == 4.0 and s.stat("night_now") == 1.0, "лучшая ночь")
	t.far(50.0, true)
	t.far(70.0, false)
	t.far(30.0, true)
	check(s.records["shot_m"] == 50.0 and s.stat("far") == 70.0 and s.longest() == 70.0, "самый дальний выстрел: любое оружие, у гарпуна свой рекорд")
	var cfg: Dictionary = _data.balance["day"]
	for lamp: int in [2, 0, 1]:
		var c: DayClock = DayClock.new(cfg)
		var f: GameState = GameState.new()
		var u: Tally = Tally.new(f)
		var sec: float = 0.0
		while sec < 3600.0:
			c.advance(1.0)
			sec += 1.0
			u.live(1.0, c, lamp, 0.01, true, true)
		check(f.stat("full_night") == (1.0 if lamp == 2 else 0.0) and f.stat("dark_night") == (1.0 if lamp == 0 else 0.0), "ночь под лампой %d" % lamp)
		check(is_equal_approx(f.stat("storm_sec"), 3600.0), "шторм на галерее считается")


## Отделка: не меньше шестидесяти, только за монеты, купленное остаётся, материалы и модели на месте.
func _test_decor() -> void:
	var dec: Decor = _data.decor
	check(dec.count() >= 60, "отделки %d позиций" % dec.count())
	var rich: GameState = GameState.new()
	rich.coins = 1000000
	rich.scrap = 777
	var before: String = JSON.stringify(_data.upgrades.stats(rich))
	var home: PackedStringArray = _nodes("res://assets/models/home.glb") + _nodes("res://assets/models/walls.glb")
	var defs: String = FileAccess.get_file_as_string("res://src/world/materials.gd")
	var spent: int = 0
	for slot: String in dec.slots:
		var ids: Dictionary = {}
		for o: Dictionary in dec.slots[slot]["options"]:
			check(not ids.has(o["id"]) and int(o["price"]) > 0, "%s.%s описано" % [slot, o["id"]])
			ids[o["id"]] = true
			for m: String in o["map"].values() if o.has("map") else []:
				check(defs.contains('\t"%s": {' % m.get_slice(":", 0)), "материал %s есть" % m)
			for n: String in ((o["skin"] if o["skin"] is Array else [o["skin"]]) if o.has("skin") else []):
				check(home.has(n), "модель %s есть" % n)
			if o.has("prop"):
				check(ResourceLoader.exists("res://assets/models/props/%s/%s.gltf" % [o["prop"][0], o["prop"][0]]), "предмет %s есть" % o["prop"][0])
			var poor: GameState = GameState.new()
			poor.scrap = 999999
			check(not dec.buy(poor, slot, o["id"]) and not dec.wear(poor, slot, o["id"]) and poor.scrap == 999999, "за лом отделку не купить")
			check(dec.buy(rich, slot, o["id"]) and not dec.buy(rich, slot, o["id"]), "%s.%s покупается один раз" % [slot, o["id"]])
			spent += int(o["price"])
			check(dec.worn(rich, slot) == o["id"], "купленное сразу стоит")
		check(dec.wear(rich, slot, "") and dec.worn(rich, slot) == "", "можно вернуть как было")
	check(rich.coins == 1000000 - spent and rich.scrap == 777 and rich.looks.size() == dec.count(), "монеты списаны точно")
	check(JSON.stringify(_data.upgrades.stats(rich)) == before, "отделка не даёт силы")
	dec.wear(rich, "walls", "brick")
	var back: GameState = GameState.from_dict(JSON.parse_string(JSON.stringify(rich.to_dict())))
	check(dec.worn(back, "walls") == "brick" and back.looks.size() == dec.count(), "отделка переживает сохранение")
	back.worn["walls"] = "нет такого"
	check(dec.worn(back, "walls") == "", "незнакомая отделка не ломает игру")


func _nodes(path: String) -> PackedStringArray:
	var out: PackedStringArray = []
	var st: SceneState = (load(path) as PackedScene).get_state()
	for i: int in st.get_node_count():
		out.append(str(st.get_node_name(i)))
	return out


## Вахта: раз в сутки с заката, пропуск ничего не отнимает, дважды не засчитывается.
func _test_watch(bal: Dictionary) -> void:
	var c: DayClock = DayClock.new(bal["day"])
	var s: GameState = GameState.new()
	c.minutes = 20.0
	check(not WatchModel.ready(s, c), "до первого заката вахты нет")
	var stood: int = 0
	var t: float = 0.0
	while t < 5.0 * 3600.0:
		c.advance(5.0)
		t += 5.0
		if WatchModel.ready(s, c) and WatchModel.number(c) != 2:
			check(c.phase() == "dusk", "вахта начинается с заката")
			check(not WatchModel.stand(s, c, bal["watch"]).is_empty(), "вахта засчитана")
			check(WatchModel.stand(s, c, bal["watch"]).is_empty(), "дважды за сутки нельзя")
			stood += 1
	check(s.watches == stood and stood == 4 and s.coins == stood * int(bal["watch"]["coins"]), "вахт за пять суток с пропуском: %d" % s.watches)
	var back: GameState = GameState.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
	check(back.watches == s.watches and back.watch_day == s.watch_day and not WatchModel.ready(back, c), "вахта переживает сохранение")


## События: ровный темп, сначала новые, нужная погода и часть суток, ничего не застревает.
func _test_events(bal: Dictionary) -> void:
	for s: int in 3:
		var rng: RandomNumberGenerator = _rng(100 + s)
		var m: EventsModel = EventsModel.new(_data.events, _data.secret_events, rng)
		var w: WeatherModel = WeatherModel.new(bal["weather"], rng)
		var clock: DayClock = DayClock.new(bal["day"])
		var seen: Dictionary = {}
		var order: Array[String] = []
		var last: Array[float] = [0.0]
		var first: Dictionary = {}
		var jumps: int = 0
		var foreign: int = 0
		var shares: Dictionary = {}
		var snow: float = 0.0
		var no_snow: float = 0.0
		var at: Array[float] = [0.0]
		var wrong: Array[int] = [0]
		m.began.connect(func(e: Dictionary) -> void:
			seen[e["id"]] = int(seen.get(e["id"], 0)) + 1
			order.append(e["id"])
			if not first.has(e["id"]):
				first[e["id"]] = at[0] / 3600.0
			wrong[0] += int(not (e["time"] as Array).has(clock.phase()) or w.share(e["weather"]) < 0.5)
			last[0] = at[0])
		while at[0] < 40.0 * 3600.0:
			at[0] += 1.0
			clock.advance(1.0)
			w.advance(1.0)
			m.advance(1.0, clock.phase(), w, seen, at[0] / 3600.0, clock.phase_left())
			for kind: String in w.types():
				var v: float = w.share(kind)
				jumps += int(absf(v - float(shares.get(kind, v))) > 0.06)
				shares[kind] = v
			if not m.active.is_empty() and m.k > 0.5 and w.share(m.active["weather"]) < 0.5:
				foreign += 1
			snow = 0.0 if w.share("snow") > 0.6 else snow + 1.0
			no_snow = maxf(no_snow, snow)
			if m.k < 0.0 or m.k > 1.0:
				wrong[0] += 1
		check(order.size() >= 11 and order.size() <= 24, "за 40 часов событий %d" % order.size())
		check(seen.size() >= 8, "разных событий за 40 часов %d" % seen.size())
		check(wrong[0] == 0, "событие пришло не вовремя")
		check(last[0] > 33.0 * 3600.0, "события не прекращаются")
		check(jumps == 0, "погода меняется без рывков, рывков %d" % jumps)
		check(foreign == 0, "явление идёт в своей погоде, чужой %d с" % foreign)
		check(no_snow < 3.5 * 3600.0, "снег приходит не реже раза в три с половиной часа, сейчас %.1f" % (no_snow / 3600.0))
		for e: Dictionary in _data.events["events"]:
			if e.has("by"):
				check(float(first.get(e["id"], 99.0)) < float(e["by"]) + 1.6, "%s успевает к %.1f ч" % [e["name"], float(first.get(e["id"], 99.0))])
	check(_data.events["events"].size() + _data.secret_events.size() >= 8, "видов событий не меньше восьми")


func _test_steal() -> void:
	var g: GameState = GameState.new()
	for i: int in 8:
		g.box.append({"id": "rare" if i % 4 == 3 else "x%d" % i, "scrap": 5})
	var out: Array = g.steal(func(r: Dictionary) -> bool: return r["id"] == "rare")
	check(out.size() == 3 and g.box.size() == 5, "чудище берёт до трёх вещей")
	check(out.all(func(r: Dictionary) -> bool: return r["id"] != "rare"), "редкое не берёт")
	g.box = [{"id": "rare", "scrap": 5}]
	check(g.steal(func(r: Dictionary) -> bool: return r["id"] == "rare").is_empty() and g.box.size() == 1, "единственная редкая вещь остаётся")


func _test_models() -> void:
	var all: Array = _data.all_finds
	check(all.size() == 100, "находок 100, сейчас %d" % all.size())
	for f: Dictionary in all:
		check(_data.model_path(f) != "", "у находки %s есть модель" % f["id"])


func _test_nets(bal: Dictionary) -> void:
	var t: float = 1.0e9
	check(NetsModel.count(t, t + 3600.0 * 5.0, 3.0, 12.0) == 15, "сети: 5 часов по 3")
	check(NetsModel.count(t, t + 3600.0 * 400.0, 8.0, 12.0) == 96, "сети: не больше 12 часов")
	check(NetsModel.count(t, t - 9999.0, 8.0, 12.0) == 0, "сети: часы назад дают ноль")
	check(NetsModel.count(t, t + 9999.0, 0.0, 12.0) == 0, "сети: без сетей пусто")
	check(NetsModel.count(0.0, t, 5.0, 12.0) == 0, "сети: ещё не закинуты")
	var at: float = t
	var got: int = 0
	for i: int in 40:
		var now: float = t + 700.0 * (i + 1)
		got += NetsModel.count(at, now, 5.0, 12.0)
		at = NetsModel.after(at, now, 5.0, 12.0) if NetsModel.count(at, now, 5.0, 12.0) > 0 else at
	check(absi(got - int(28000.0 / 720.0)) <= 1, "сети: частая проверка не теряет остаток, %d" % got)
	check(NetsModel.after(t, t - 5.0, 5.0, 12.0) == t - 5.0, "сети: отсчёт переезжает на новые часы")
	check(int(bal["hoist"]["price"]) <= 80, "подъёмник чинится в первые минуты")


func _test_clock(cfg: Dictionary) -> void:
	var c: DayClock = DayClock.new(cfg)
	check(c.phase() == "day", "игра начинается днём")
	c.minutes = 0.0
	var spent: Dictionary = {}
	for i: int in 3600:
		spent[c.phase()] = float(spent.get(c.phase(), 0.0)) + 1.0 / 60.0
		c.advance(1.0)
	c.advance(0.01)
	check(c.day_index == 1, "сутки длятся 60 минут")
	for p: String in DayClock.PHASES:
		check(absf(float(spent[p]) - float(cfg[p])) < 0.1, "длина фазы " + p)
	c.minutes = 20.0
	check(c.sleep() == "dusk", "днём сон до заката")
	c.minutes = 50.0
	check(c.sleep() == "dawn" and c.day_index == 2, "ночью сон до рассвета")
	c.minutes = 50.0
	check(is_equal_approx(c.night_amount(), 1.0), "ночью темно")
	var prev: float = -1.0
	for i: int in 2400:
		c.minutes = i * 0.025
		var n: float = c.night_amount()
		if prev >= 0.0:
			check(absf(n - prev) < 0.05, "темнота меняется плавно на %.2f" % c.minutes)
		prev = n
	c.speed = 2.0
	c.minutes = 0.0
	c.advance(60.0)
	check(is_equal_approx(c.minutes, 2.0), "скорость суток")
	c.advance(-500.0)
	check(is_equal_approx(c.minutes, 2.0), "время не идёт назад")


func _test_weather(cfg: Dictionary) -> void:
	var w: WeatherModel = WeatherModel.new(cfg, _rng(5))
	var seen: Dictionary = {}
	for i: int in 40000:
		w.advance(1.0)
		var sum: float = 0.0
		for k: String in w.types():
			sum += w.share(k)
		if absf(sum - 1.0) > 0.001:
			check(false, "доли погоды дают единицу")
			break
		seen[w.current] = true
	check(seen.size() == w.types().size(), "бывает вся погода: " + str(seen.keys()))
	# Все виды поровну, смена раз в 5–12 минут, та же погода через одну почти не возвращается.
	var time: Dictionary = {}
	var order: Array[String] = []
	for i: int in 200 * 3600:
		w.advance(1.0)
		var kind: String = w.main_kind()
		time[kind] = int(time.get(kind, 0)) + 1
		if order.is_empty() or order[-1] != kind:
			order.append(kind)
	for kind: String in w.types():
		var part: float = float(time.get(kind, 0)) / (200.0 * 3600.0)
		check(part > 0.11 and part < 0.18, "погоды поровну: %s %.0f%%" % [kind, part * 100.0])
	check(200.0 * 60.0 / order.size() < 10.0, "погода меняется раз в %.1f мин" % (200.0 * 60.0 / order.size()))
	var back: int = 0
	for i: int in range(2, order.size()):
		back += int(order[i] == order[i - 2])
	check(back < order.size() * 0.03, "та же погода через одну: %d из %d" % [back, order.size()])
	# Просьба посреди перехода ждёт его конца, даже если просят вернуть прежнюю погоду.
	w.change_to("overcast", true)
	w.change_to("rain")
	w.advance(30.0)
	var before: float = w.share("rain")
	w.change_to("overcast")
	check(is_equal_approx(w.share("rain"), before), "просьба посреди перехода не даёт рывка")
	for i: int in 200:
		w.advance(1.0)
	check(w.current == "overcast" and w.share("overcast") > 0.99, "прежняя погода вернулась после перехода")


func _test_finds(finds: Array[Dictionary], bal: Dictionary) -> void:
	check(finds.size() + 30 == 100, "в открытом списке 70 находок")
	var by_id: Dictionary = {}
	for f: Dictionary in finds:
		check(not by_id.has(f["id"]), "нет двойников: " + str(f["id"]))
		by_id[f["id"]] = f
		check(str(f["g"]) in ["m", "f", "n", "p"] and float(f["weight"]) > 0.0, "род и редкость: " + str(f["id"]))
	for f: Dictionary in _data.finds:
		check(ResourceLoader.exists(_data.model_path(f)), "есть модель " + str(f["model"]))
	# Всё открыто: выпадает каждая находка из моря и каждая рыба.
	var t: FindsTable = FindsTable.new(finds, bal["conditions"], _rng(7), bal["economy"]["fade_old"])
	var full: Dictionary = {"tier": 9, "bought": 99, "rifle": 1.0}
	var seen: Dictionary = {}
	var conds: Dictionary = {}
	for i: int in 24000:
		var phase: String = DayClock.PHASES[i % 4]
		var r: Dictionary = t.roll(phase, 1.0, [], "rod" if i % 2 == 0 else "drift", full)
		var f: Dictionary = by_id[r["id"]]
		seen[r["id"]] = true
		conds[int(r["condition"])] = true
		if not (float(r["kg"]) >= float(f["kg"][0]) - 0.06 and float(r["kg"]) <= float(f["kg"][1]) + 0.06 and int(r["scrap"]) >= 1 and phase in f["time"]):
			check(false, "вес, лом и время находки " + str(r))
	check(seen.size() == finds.size(), "выпадает всё: %d из %d" % [seen.size(), finds.size()])
	check(conds.size() == 4, "выпадают все состояния")
	# В начале приходит только простое, и пусто не бывает.
	var start: Dictionary = _data.upgrades.stats(GameState.new())
	for i: int in 2000:
		var r: Dictionary = t.roll(DayClock.PHASES[i % 4], 1.0, [], "rod" if i % 2 == 0 else "drift", start)
		if r.is_empty() or int(by_id[r["id"]]["tier"]) > 0 or float(r["kg"]) > float(start["fish_kg" if i % 2 == 0 else "max_kg"]) + 0.1:
			check(false, "в начале только простое и посильное: " + str(r))


func _test_drift(bal: Dictionary) -> void:
	var m: DriftModel = DriftModel.new(bal["drift"], _rng(11))
	var spawns: int = 0
	var seconds: int = 36000
	for i: int in seconds:
		if m.step(1.0, 3):
			spawns += 1
	var mean: float = float(seconds) / spawns
	check(mean >= 12.0 and mean <= 20.0, "предмет в среднем раз в 12–20 секунд, вышло %.1f" % mean)
	for i: int in 500:
		check(not m.step(1.0, 6), "не больше шести предметов")
	m = DriftModel.new(bal["drift"], _rng(12))
	var gap: int = 0
	var worst: int = 0
	for i: int in seconds:
		gap += 1
		if m.step(1.0, 0):
			worst = maxi(worst, gap)
			gap = 0
	check(worst <= 40, "пусто не дольше 40 секунд, вышло %d" % worst)
	_test_visits(bal)


## Двадцать суток подряд при каждом положении рычага: сколько чудищ пришло за ночь и за день.
func _test_visits(bal: Dictionary) -> void:
	for level: int in 3:
		for speed: float in [1.0, 2.0]:
			var clock: DayClock = DayClock.new(bal["day"])
			clock.speed = speed
			clock.minutes = 0.0
			var m: VisitsModel = VisitsModel.new(bal["visits"], _rng(40 + level), {})
			var came: Dictionary = {}
			var last: float = -1e9
			for i: int in int(20 * 3600 / speed):
				clock.advance(1.0)
				# Каждые десять минут смотритель на две уходит внутрь, а план каждую минуту переживает перезапуск.
				if i % 60 == 0:
					m = VisitsModel.new(bal["visits"], _rng(i), JSON.parse_string(JSON.stringify(m.plan)))
				if m.step(1.0, clock.day_index, clock.phase(), clock.phase_progress(), level, 0, i % 600 > 120):
					var key: String = "%d %s" % [clock.day_index, clock.phase()]
					came[key] = int(came.get(key, 0)) + 1
					check(i - last > 90, "между визитами есть перерыв") if came[key] > 1 else null
					last = i
			for d: int in 20:
				check(int(came.get("%d day" % d, 0)) == 1, "днём приходит одно чудище")
				check(int(came.get("%d night" % d, 0)) == [0, 2, 3][level], "ночью при рычаге %d чудищ %d" % [level, int(came.get("%d night" % d, 0))])
				check(not came.has("%d dawn" % d) and not came.has("%d dusk" % d), "на рассвете и закате тихо")
	var m: VisitsModel = VisitsModel.new(bal["visits"], _rng(5), {})
	var sec: int = 0
	while not m.step(1.0, 0, "night", sec / 1200.0, 2, 0, true, true) and sec < 1200:
		sec += 1
	check(sec < 60, "самое первое ночное чудище приходит сразу, вышло %d с" % sec)


func _test_state(finds: Array[Dictionary], bal: Dictionary) -> void:
	var t: FindsTable = FindsTable.new(finds, bal["conditions"], _rng(3))
	var s: GameState = GameState.new()
	var last: int = 0
	for i: int in 400:
		var r: Dictionary = t.roll("night", 1.8)
		var had: bool = s.collection.has(r["id"])
		var res: Dictionary = s.add_find(r, i * 0.1)
		check(res["new"] == not had, "новая находка отмечена")
		check(s.scrap > last, "лом только растёт")
		last = s.scrap
	var copy: GameState = GameState.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
	check(copy.scrap == s.scrap and copy.collection.size() == s.collection.size() and is_equal_approx(copy.records["kg"], s.records["kg"]), "сохранение и чтение без потерь")
	# Старое сохранение первого этапа читается целиком, испорченные поля не роняют игру.
	var old: GameState = GameState.from_dict({"version": 1, "scrap": 512, "lamp_level": 2, "collection": {"barrel": {"count": 3, "best_kg": 40.0, "best_condition": 2}}, "records": {"kg": 40.0, "kg_id": "barrel", "shot_m": 30.0, "catches": 3}})
	check(old.scrap == 512 and int(old.collection["barrel"]["count"]) == 3 and old.upgrades.is_empty() and int(old.records["catches"]) == 3, "старое сохранение читается")
	check(GameState.from_dict({"upgrades": [], "box": {}, "stats": null}).upgrades is Dictionary, "чужие типы полей не ломают чтение")
	var empty: GameState = GameState.from_dict({})
	check(empty.scrap == 0 and empty.lamp_level == 1, "пустое сохранение читается")


func _test_upgrades(finds: Array[Dictionary]) -> void:
	var up: Upgrades = _data.upgrades
	var s: GameState = GameState.new()
	check(up.count_all() == 85, "85 улучшений, вышло %d" % up.count_all())
	check(not up.buy(s, "harpoon.winch"), "без лома купить нельзя")
	s.scrap = int(up.next(s, "harpoon.winch")["price"])
	check(up.buy(s, "harpoon.winch") and s.scrap == 0 and Upgrades.level(s, "harpoon.winch") == 1, "покупка списывает цену")
	s.scrap = 1000000000
	check(up.barrier(s, "harpoon.barrel") == "", "следующий уровень доступен")
	check(up.next(s, "light.beyond").is_empty(), "бесконечная ветка ждёт конца прокачки")
	# Покупаем всё: числа только улучшаются, тупиков нет.
	var good: Dictionary = {"range": 1, "speed": 1, "max_kg": 1, "damage": 1, "zoom": 1, "tier": 1, "lamp_power": 1, "scrap_k": 1, "rare": 1, "supply": -1, "reel_factor": -1, "reload": -1, "flicker": -1}
	var before: Dictionary = up.stats(s)
	var steps: int = 0
	while up.total(s) < up.count_all() and steps < 200:
		steps += 1
		var any: bool = false
		for it: Dictionary in up.items:
			if up.buy(s, it["id"]):
				any = true
				var now: Dictionary = up.stats(s)
				for key: String in good:
					if now.has(key) and (float(now[key]) - float(before[key])) * int(good[key]) < -0.0001:
						check(false, "%s ухудшает %s" % [it["id"], key])
				before = now
		check(any, "всегда есть что купить, куплено %d" % up.total(s))
		if not any:
			break
	check(up.total(s) == up.count_all(), "куплено всё")
	var p1: int = int(up.next(s, "light.beyond")["price"])
	check(up.buy(s, "light.beyond") and int(up.next(s, "light.beyond")["price"]) > p1, "бесконечная ветка дорожает")
	# Сменные детали: чужую и ненайденную поставить нельзя, снять можно всегда.
	var parts: Array[Dictionary] = finds.filter(func(f: Dictionary) -> bool: return f.has("slot"))
	check(parts.size() == 15, "15 сменных деталей")
	for p: Dictionary in parts:
		var c: GameState = GameState.new()
		check(not up.fit(c, p["slot"], p["id"]), "ненайденная деталь не ставится")
		c.collection[p["id"]] = {"count": 1, "best_kg": 1.0, "best_condition": 0}
		var a: Dictionary = up.stats(c)
		check(up.fit(c, p["slot"], p["id"]) and up.stats(c) != a, "деталь %s меняет числа" % p["id"])
		check(up.fit(c, p["slot"], "") and up.stats(c) == a, "снятая деталь возвращает числа")


func _test_fight(bal: Dictionary) -> void:
	var st: Dictionary = _data.upgrades.stats(GameState.new())
	for kg: float in [0.3, 5.0, 60.0, 400.0]:
		for hold: int in 3:
			var f: FishFight = FishFight.new(kg, st["zone"], st["fish_speed"], bal["fishing"], kg)
			var done: bool = false
			while not done and f.seconds < 600.0:
				# Всё время тянуть, не трогать вовсе, играть по-человечески.
				done = f.step(0.05, hold == 0 or (hold == 2 and f.tension < lerpf(f.lo, f.hi, 0.6)))
				if f.left > 1.0 or f.tension < 0.0 or f.tension > 1.0:
					check(false, "леска и натяжение в пределах")
			check(f.left <= 1.0, "рыба не срывается")
			if hold == 2:
				check(done and f.seconds < 120.0, "рыба %.1f кг поймана за %.0f с" % [kg, f.seconds])


func _test_creatures(bal: Dictionary) -> void:
	var all: Array = _data.creatures_by_id.values()
	check(all.size() == 15, "15 существ")
	var seen: Dictionary = {}
	for i: int in 3000:
		var night: bool = i % 2 == 0
		var c: Dictionary = CreatureTable.pick(all, "night" if night else "day", 2, 9, _rng(i), bal["guests"])
		seen[c["id"]] = true
		check(PlayerModel.reward(c, _data.upgrades.stats(GameState.new()), bal) > 0, "награда за существо") if i < 60 else null
	check(seen.size() == 15, "приходят все существа, вышло %d" % seen.size())
	check(CreatureTable.pick(all, "night", 0, 9, _rng(1), bal["guests"]).is_empty(), "в темноте ночных чудищ нет")
	# Самое начало: лампа не улучшена, а чудища уже разные и не повторяются подряд.
	for when: Array in [["night", 5], ["day", 3]]:
		var recent: Array = []
		var count: Dictionary = {}
		var was: String = ""
		var r: RandomNumberGenerator = _rng(77)
		for i: int in 400:
			var c: Dictionary = CreatureTable.pick(all, when[0], 2, 0, r, bal["guests"], recent)
			if c["id"] == was:
				check(false, "один и тот же чудище дважды подряд")
			was = c["id"]
			check(not c.get("giant", false), "великаны ждут сильной лампы") if i < 60 else null
			count[was] = int(count.get(was, 0)) + 1
			CreatureTable.remember(recent, was, bal["guests"])
		check(count.size() == int(when[1]), "в начале приходит видов: %d" % count.size())
		check(int(count.values().max()) < 400 * 0.45, "никто не приходит слишком часто")
	# Первые часы игры: незнакомые не заставляют себя ждать.
	for lap: int in 8:
		var recent: Array = []
		var known: Dictionary = {}
		var r: RandomNumberGenerator = _rng(200 + lap)
		for day: int in 4:
			for i: int in 4:
				var c: Dictionary = CreatureTable.pick(all, "day" if i == 0 else "night", 2, 0, r, bal["guests"], recent, known)
				CreatureTable.remember(recent, c["id"], bal["guests"])
				known[c["id"]] = 1
		check(known.size() >= 7, "за четверо суток разных чудищ %d из 8" % known.size())


func _test_save() -> void:
	var dir: String = OS.get_cache_dir().path_join("smotritel_test_%d" % OS.get_process_id())
	DirAccess.make_dir_recursive_absolute(dir)
	var path: String = dir.path_join("save.json")
	var st: SaveStore = SaveStore.new(path, 3)
	check(st.read().is_empty(), "нет сохранения: пустой словарь")
	for i: int in 5:
		check(st.write({"n": i}), "запись %d" % i)
	check(int(st.read()["n"]) == 4, "читается последнее")
	check(int(st._read_one(st.copy_path(2))["n"]) == 2, "хранятся три копии")
	_write_raw(path, "испорчено")
	check(int(st.read()["n"]) == 3, "повреждённое сохранение: берётся копия")
	check(st.write({"n": 9}), "запись поверх повреждённого")
	check(int(st.read()["n"]) == 9 and int(st._read_one(st.copy_path(1))["n"]) == 3, "хорошая копия не вытеснена")
	check(SaveStore.place("save.json") == "user://probe/save.json", "проверки не видят сохранение игрока")
	var first: GDScript = load("res://src/core/settings.gd")
	for pair: Array in [["ru", "ru"], ["en", "en"], ["de", "en"], ["", "en"]]:
		check(first.first_language(pair[0]) == pair[1], "первый запуск при системе «%s»: %s" % pair)
	# В фоне: частые записи не теряют последнюю и не портят копии.
	for i: int in 40:
		st.write_later({"n": 100 + i})
	st.finish()
	check(int(st.read()["n"]) == 139, "фоновая запись: на диске последнее")
	st.write_later({"n": 200})
	check(st.write({"n": 201}) and int(st.read()["n"]) == 201, "запись при выходе главнее фоновой")
	st.finish()
	check(int(st.read()["n"]) == 201 and not st._read_one(st.copy_path(1)).is_empty(), "после выхода ничего старого не дописалось")
	# Удаление прогресса: прежняя игра переезжает целиком, старые копии не возвращаются.
	_write_raw(dir.path_join("side.png"), "картинка")
	st.write_later({"n": 300})
	var moved: String = st.retire(["side.png", "нет такого"])
	check(moved != "" and st.read().is_empty() and not FileAccess.file_exists(dir.path_join("side.png")), "после удаления игра пуста")
	check(int(SaveStore.new(moved.path_join("save.json"), 3).read()["n"]) == 300 and FileAccess.file_exists(moved.path_join("side.png")), "удалённая игра лежит в копии")
	check(st.write({"n": 1}) and int(st.read()["n"]) == 1, "после удаления пишется новая игра")
	var again: String = st.retire()
	check(again != "" and again != moved and int(st._read_one(moved.path_join("save.json"))["n"]) == 300, "второе удаление не затирает первую копию")
	for d: String in [moved, again, dir.path_join("backup"), dir]:
		for f: String in DirAccess.get_files_at(d):
			DirAccess.remove_absolute(d.path_join(f))
		DirAccess.remove_absolute(d)
	check(not DirAccess.dir_exists_absolute(dir), "проверка сохранения убрала за собой")
	_test_told()


## Каждая подсказка показывается один раз за игру и помнится в сохранении.
func _test_told() -> void:
	var s: GameState = GameState.new()
	check(s.tell("gun") and not s.tell("gun") and s.tell("theft"), "подсказка показывается один раз")
	var again: GameState = GameState.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
	check(not again.tell("gun") and not again.tell("theft") and again.tell("reel"), "показанные подсказки помнятся")
	var old: Dictionary = GameState.new().to_dict()
	old.erase("told")
	check(GameState.from_dict(old.duplicate(true)).told.is_empty(), "прежнее пустое сохранение: подсказки впереди")
	old["records"]["catches"] = 5
	old["stats"] = {"stolen": 3.0}
	var known: GameState = GameState.from_dict(old)
	check(not known.tell("gun") and not known.tell("theft") and known.tell("reel"), "прежнее сохранение: сделанному не учат заново")


func _write_raw(path: String, text: String) -> void:
	var f: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()
