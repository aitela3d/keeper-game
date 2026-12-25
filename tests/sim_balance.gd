extends SceneTree
## Симуляция баланса: 60 игровых часов для ловли, рыбалки и смешанной игры. Чудища приходят по расписанию сами, до четырёх за сутки.
## -- prices   пересчитать цены в data/upgrades.json. Без параметров: проверка и docs/balance.md

const STYLES: Array[String] = ["harpoon", "fish"]
const RU: Dictionary = {"harpoon": "Ловля", "fish": "Рыбалка", "mixed": "Смешанно"}
const HOURS: Array[float] = [1, 4, 5, 10, 20, 40, 60]
const WANT: Dictionary = {1.0: 6, 4.0: 11, 10.0: 20, 20.0: 34, 40.0: 64, 60.0: 85}

var bal: Dictionary
var finds: Array[Dictionary] = []
var by_id: Dictionary = {}
var beasts: Array = []
var table: Dictionary
var story: Array = []
var deeds: Deeds


func _json(path: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(path))


func _init() -> void:
	bal = _json("res://data/balance.json")
	table = _json("res://data/upgrades.json")
	var secret: Dictionary = _json("res://docs/secret/data/finds.json")
	story = secret["story_hours"]
	for f: Dictionary in (_json("res://data/finds.json")["finds"] as Array) + (secret["finds"] as Array):
		finds.append(f)
		by_id[f["id"]] = f
	beasts = (_json("res://data/creatures.json")["creatures"] as Array) + (_json("res://docs/secret/data/night.json")["creatures"] as Array)
	deeds = Deeds.new(_json("res://data/ranks.json"), _json("res://data/achievements.json"), _json("res://docs/secret/data/achievements.json")["list"], finds, beasts, table["items"])
	if "ranks" in OS.get_cmdline_user_args():
		_ranks()
	elif "prices" in OS.get_cmdline_user_args():
		_prices()
	else:
		_check()
	quit()


func _model(s: int) -> PlayerModel:
	var r: RandomNumberGenerator = RandomNumberGenerator.new()
	r.seed = s
	return PlayerModel.new(bal, Upgrades.new(table, by_id), finds, beasts, r)


## Доход в минуту при первых n покупках.
func _income(n: int, style: String, hours: float) -> float:
	var m: PlayerModel = _model(n * 31 + style.hash() % 1000)
	for it: Dictionary in table["items"]:
		for l: Dictionary in it["levels"]:
			if int(l["order"]) < n:
				m.state.upgrades[it["id"]] = Upgrades.level(m.state, it["id"]) + 1
	m.refresh()
	var t: float = 0.0
	while t < hours * 3600.0:
		t += m.act(style)
	return float(m.state.scrap) / (t / 60.0)


func _pause(n: int) -> float:
	var e: Dictionary = bal["economy"]
	return minf(float(e["first_pause_minutes"]) * pow(float(e["pause_grow"]), n), float(e["max_pause_minutes"]))


func _nice(v: float) -> int:
	var step: float = 5.0 if v < 300.0 else (10.0 if v < 1000.0 else (50.0 if v < 5000.0 else 100.0))
	return int(maxf(roundf(v / step) * step, 5.0))


func _prices() -> void:
	var rows: Array = []
	for n: int in range(0, 86, 5):
		var row: Array = [n]
		for s: String in STYLES:
			row.append(_income(n, s, 8.0))
		rows.append(row)
		print("после %2d покупок, лом в минуту: ловля %.0f, рыбалка %.0f" % row)
	for it: Dictionary in table["items"]:
		for l: Dictionary in it["levels"]:
			var n: float = float(l["order"])
			var i: int = mini(int(n / 5.0), rows.size() - 2)
			var a: float = (float(rows[i][1]) + float(rows[i][2])) / 2.0
			var b: float = (float(rows[i + 1][1]) + float(rows[i + 1][2])) / 2.0
			l["price"] = _nice(lerpf(a, b, n / 5.0 - i) * _pause(int(n)) * 0.95 * float(bal["economy"]["price_k"]))
	var last: Array = rows[-1]
	table["endless"]["price"] = _nice((float(last[1]) + float(last[2])) / 2.0 * 30.0 * float(bal["economy"]["price_k"]))
	var f: FileAccess = FileAccess.open("res://data/upgrades.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(table, " ", false))


## Пороги рангов по желаемым часам, среднее по смешанной игре. -- ranks
func _ranks() -> void:
	var t: Dictionary = _json("res://data/ranks.json")
	var runs: Array = []
	for s: int in 3:
		runs.append(_run("mixed", 100 + s * 7))
	var from: Array = []
	for h: float in t["hours"]:
		var v: float = 0.0
		for r: Dictionary in runs:
			v += float((r["xp"] as Dictionary)[snappedf(h, 0.05)]) / runs.size()
		from.append(int(snappedf(v, 10.0 if v < 1000.0 else 100.0)))
	from[0] = 0
	t["from"] = from
	var rate: float = (float(from[-1]) - float(from[-3])) / (float(t["hours"][-1]) - float(t["hours"][-3]))
	t["endless"]["step"] = int(snappedf(rate * 3.0, 100.0))
	print(from, " ", t["endless"])
	var f: FileAccess = FileAccess.open("res://data/ranks.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(t, " ", false))


func _run(style: String, s: int) -> Dictionary:
	var m: PlayerModel = _model(s)
	var out: Dictionary = {"bought": {}, "kinds": {}, "earned": {}, "open": {}, "gap": 0.0}
	var mark: int = 0
	var now: String = style if style != "mixed" else "harpoon"
	var switch_at: float = 1200.0
	var told: int = 0
	var last_buy: float = 0.0
	var xps: Dictionary = {}
	var next_xp: float = 0.0
	while mark < HOURS.size():
		m.act(now)
		var h: float = m.state.played_seconds / 3600.0
		if style == "mixed" and m.state.played_seconds > switch_at:
			now = STYLES[(STYLES.find(now) + 1) % STYLES.size()]
			switch_at += 1200.0
		if told < story.size() and h > float(story[told]):
			for f: Dictionary in finds:
				if str(f["group"]) == "story" and int(f["step"]) == told:
					m.state.add_find(m.table.make(f))
			told += 1
		var best: String = ""
		var cost: int = 1 << 30
		for it: Dictionary in table["items"]:
			var b: String = m.up.barrier(m.state, it["id"])
			if b == "" or b == "scrap":
				var p: int = int(m.up.next(m.state, it["id"])["price"])
				if p < cost:
					cost = p
					best = it["id"]
		if best != "" and m.up.buy(m.state, best):
			m.refresh()
			out["gap"] = maxf(out["gap"], h - last_buy)
			last_buy = h
			var key: String = "%s%d" % [best, Upgrades.level(m.state, best)]
			out["open"][key] = h
		if h >= next_xp:
			# Вахту в модели стоят два раза из трёх, достижений около полутора в час.
			m.state.watches = int(h * 0.67)
			xps[snappedf(next_xp, 0.05)] = deeds.xp(m.state) + int(minf(50.0, 6.0 + h * 1.4) * float(deeds.ranks["gain"]["deed"])) * int(h > 0.1)
			next_xp += 0.05
		if h >= HOURS[mark]:
			out["bought"][HOURS[mark]] = m.up.total(m.state)
			out["kinds"][HOURS[mark]] = m.state.collection.size()
			out["earned"][HOURS[mark]] = m.state.stat("scrap")
			mark += 1
	out["beasts"] = m.state.creatures.size()
	out["hunt"] = float(m.hunted) / maxf(m.state.stat("scrap"), 1.0)
	out["visits"] = m.visits
	out["xp"] = xps
	out["state"] = m.state
	out["catches"] = m.state.records["catches"]
	return out


func _check() -> void:
	var t0: int = Time.get_ticks_msec()
	var md: String = "# Баланс\n\nСимуляция `godot --headless --path . --script tests/sim_balance.gd`: 60 игровых часов, ловля, рыбалка и смешанная игра, по три прогона с разными случайными числами. Покупается самое дешёвое из доступного. В модели есть промахи, паузы и ходьба (занят делом 80% времени). Чудища приходят сами, до четырёх за игровые сутки, и смотритель каждый раз бросает дело, чтобы их прогнать.\n"
	var fails: Array[String] = []
	var all: Dictionary = {}
	for style: String in STYLES + (["mixed"] as Array[String]):
		var runs: Array = []
		for s: int in 3:
			runs.append(_run(style, 100 + s * 7))
		all[style] = runs
	md += "\n## Куплено улучшений\n\n| Часов | 1 | 4 | 10 | 20 | 40 | 60 |\n|---|---|---|---|---|---|---|\n| Нужно | 6 | 11 | 20 | 34 | 64 | 85 |\n"
	for style: String in all:
		md += "| %s |" % RU[style]
		for h: float in WANT:
			var v: float = _avg(all[style], "bought", h)
			md += " %.1f |" % v
			var allow: float = 1.0 if h == 1.0 else maxf(float(WANT[h]) * 0.1, 1.0)
			if absf(v - float(WANT[h])) > allow + 0.01:
				fails.append("%s, %d ч: куплено %.1f вместо %d" % [RU[style], int(h), v, WANT[h]])
		md += "\n"
	md += "\n## Видов находок (из 100)\n\n| Часов | 1 | 5 | 10 | 20 | 40 |\n|---|---|---|---|---|---|\n| Нужно около | 10–14 | 35 | 60 | 76 | 96 |\n"
	for style: String in all:
		md += "| %s |" % RU[style]
		for h: float in [1.0, 5.0, 10.0, 20.0, 40.0]:
			md += " %.0f |" % _avg(all[style], "kinds", h)
		md += "\n"
	for pair: Array in [[1.0, 12.0, 2.0], [5.0, 35.0, 4.0], [10.0, 60.0, 6.0], [20.0, 76.0, 8.0], [40.0, 96.0, 3.0]]:
		var v: float = _avg(all["mixed"], "kinds", pair[0])
		if absf(v - float(pair[1])) > float(pair[2]):
			fails.append("смешанно, %d ч: видов %.0f вместо %d" % [int(pair[0]), v, int(pair[1])])
	md += "\n## Заработано лома\n\n| Часов | 1 | 4 | 10 | 20 | 40 | 60 |\n|---|---|---|---|---|---|---|\n"
	for style: String in all:
		md += "| %s |" % RU[style]
		for h: float in WANT:
			md += " %d |" % roundi(_avg(all[style], "earned", h))
		md += "\n"
	md += "| Разница между занятиями |"
	for h: float in WANT:
		var lo: float = INF
		var hi: float = 0.0
		for style: String in STYLES:
			var v: float = _avg(all[style], "earned", h)
			lo = minf(lo, v)
			hi = maxf(hi, v)
		md += " %.0f%% |" % ((hi / lo - 1.0) * 100.0)
		if hi / lo > 1.2:
			fails.append("%d ч: доходы занятий отличаются на %.0f%%" % [int(h), (hi / lo - 1.0) * 100.0])
	md += "\n\n## Ключевые открытия, смешанная игра\n\n| Что | Нужно, ч | Вышло, ч |\n|---|---|---|\n"
	for row: Array in [["light.searchlights1", "Прожектор", 1.5], ["rifle.barrel1", "Винтовка", 6.5], ["light.radar1", "Радар", 10.0], ["fishing.crane1", "Кран", 10.5], ["light.lamp4", "Большой луч", 20.0]]:
		var sum: float = 0.0
		for r: Dictionary in all["mixed"]:
			sum += float(r["open"].get(row[0], 99.0)) / 3.0
		md += "| %s | %.0f | %.1f |\n" % [row[1], row[2], sum]
		if absf(sum - float(row[2])) > maxf(0.35, float(row[2]) * 0.2):
			fails.append("%s открывается в %.1f ч вместо %.0f" % [row[1], sum, row[2]])
	md += "\nРазных чудищ за 60 часов смешанной игры: %d из 15, всего приходило %d. Они дают %.0f%% всего лома. Самая долгая пауза между покупками: %.0f мин.\n" % [int(all["mixed"][0]["beasts"]), int(all["mixed"][0]["visits"]), float(all["mixed"][0]["hunt"]) * 100.0, float(all["mixed"][0]["gap"]) * 60.0]
	md += "\n**Итог: %s**\n" % ("все требования разделов 6.1 и 6.4 выполнены" if fails.is_empty() else "не выполнено: " + "; ".join(fails))
	print(md)
	print("расчёт %.0f с" % ((Time.get_ticks_msec() - t0) / 1000.0))
	var f: FileAccess = FileAccess.open("res://docs/balance.md", FileAccess.WRITE)
	f.store_string(md)


func _avg(runs: Array, key: String, h: float) -> float:
	var s: float = 0.0
	for r: Dictionary in runs:
		s += float(r[key][h])
	return s / runs.size()
