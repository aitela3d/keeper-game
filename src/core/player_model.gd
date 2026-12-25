class_name PlayerModel
extends RefCounted
## Смотритель без графики: считает, сколько лома приносит занятие при данных улучшениях. Нужен только проверкам баланса.

const ACTIVE: float = 0.80

var bal: Dictionary
var up: Upgrades
var table: FindsTable
var creatures: Array
var rng: RandomNumberGenerator
var state: GameState = GameState.new()
var st: Dictionary = {}
var clock: float = 6.0
var night: bool = false
var rare: float = 1.0
var _queue: float = 2.0
var _passive: float = 0.0
var _visits: VisitsModel
var _day: int = 0
## Сколько лома принесли чудища и сколько их было.
var hunted: int = 0
var visits: int = 0


func _init(b: Dictionary, u: Upgrades, finds: Array[Dictionary], beasts: Array, r: RandomNumberGenerator) -> void:
	bal = b
	up = u
	rng = r
	creatures = beasts
	_visits = VisitsModel.new(b["visits"], r)
	table = FindsTable.new(finds, b["conditions"], r, b["economy"]["fade_old"])
	refresh()


func refresh() -> void:
	st = up.stats(state)


func phase() -> String:
	return "dawn" if clock < 5.0 else ("day" if clock < 35.0 else ("dusk" if clock < 40.0 else "night"))


## Проходит время: сутки, течение приносит предметы, сети и кран работают сами.
func _pass(sec: float) -> void:
	clock += sec / 60.0
	if clock >= 60.0:
		clock -= 60.0
		_day += 1
	night = phase() == "night"
	rare = 1.8 * float(st["rare"]) * float(st["night_rare"]) if night else 1.0 + (float(st["rare"]) - 1.0) * 0.5
	var gap: float = 0.5 * (float(bal["drift"]["interval_min"]) + float(bal["drift"]["interval_max"])) * float(st["supply"]) * (float(st["supply_night"]) if night else 1.0)
	_queue = minf(_queue + sec / gap, 4.0)
	state.played_seconds += sec
	_passive += sec / 3600.0
	if _passive > 0.25:
		var n: float = _passive * float(st["crane_hour"]) * float(bal["economy"]["crane_k"])
		while rng.randf() < n:
			n -= 1.0
			_take(table.roll(phase(), rare, [], "drift", st, state.collection), 1.0)
		n = _passive * float(st["nets_hour"])
		while rng.randf() < n:
			n -= 1.0
			_take(table.roll(phase(), 1.0, [], "rod", st, state.collection), float(bal["fishing"]["net_value_k"]))
		_passive = 0.0


func _take(r: Dictionary, k: float) -> void:
	if r.is_empty():
		return
	r["scrap"] = maxi(1, roundi(float(r["scrap"]) * k))
	state.add_find(r)


func reel(kg: float) -> float:
	var h: Dictionary = bal["harpoon"]
	return lerpf(float(h["reel_min_seconds"]), float(h["reel_max_seconds"]), 1.0 - exp(-kg / float(st["reel_kg_scale"]))) * float(st["reel_factor"])


## Одно действие выбранного занятия, возвращает потраченные секунды.
func act(style: String) -> float:
	var t: float = 0.0
	match style:
		"harpoon": t = _harpoon()
		"fish": t = _fish()
	t /= ACTIVE
	_pass(t)
	var part: float = (clock - 40.0) / 20.0 if night else (clock - 5.0) / 30.0
	if _visits.step(t, _day, phase(), part, 2 if night else 0, 0, true):
		var h: float = _hunt() / ACTIVE
		_pass(h)
		t += h
	return t


func _harpoon() -> float:
	var aim: float = 3.6 * pow(2.0 / float(st["zoom"]), 0.35)
	var fly: float = 45.0 / float(st["speed"])
	if _queue < 1.0:
		return 5.0
	if rng.randf() < 0.24 * pow(0.35 / float(st["item_radius"]), 0.7):
		return aim + fly + float(st["back"]) + float(st["reload"])
	_queue -= 1.0
	var r: Dictionary = table.roll(phase(), rare, [], "drift", st, state.collection)
	_take(r, 1.0)
	return aim + fly + reel(r["kg"]) + float(bal["harpoon"]["show_seconds"]) + 0.95 + float(st["reload"])


func pick_creature() -> Dictionary:
	var c: Dictionary = CreatureTable.pick(creatures, "night" if night else "day", 2 if night else 0, int(st["tier"]), rng, bal["guests"], state.recent, state.creatures)
	if not c.is_empty():
		CreatureTable.remember(state.recent, c["id"], bal["guests"])
	return c


## Пришло чудище: смотритель бросает дело и прогоняет его. Возвращает потраченные секунды.
func _hunt() -> float:
	var c: Dictionary = pick_creature()
	if c.is_empty():
		return 0.0
	visits += 1
	var hp: float = c["hp"]
	var t: float = 2.5
	var rifle: bool = float(st["rifle"]) > 0.0
	var zoom: float = float(st["r_zoom"]) if rifle else float(st["zoom"])
	var p: float = clampf(0.52 + 0.05 * zoom + (0.30 * (1.0 - float(st["r_sway"]) / 0.15) if rifle else 0.0), 0.0, 0.93)
	var head: float = clampf(0.14 + 0.045 * zoom, 0.0, 0.45)
	var dmg: float = float(st["r_damage"]) if rifle else float(st["damage"])
	var rounds: int = int(st["r_rounds"])
	while hp > 0.0 and t < float(c["stay_seconds"]) - 8.0:
		if rng.randf() < p:
			hp -= dmg * (float(bal["harpoon"]["head_multiplier"]) if rng.randf() < head else 1.0)
		if rifle:
			t += float(st["r_cycle"]) + 0.9
			rounds -= 1
			if rounds <= 0:
				rounds = int(st["r_rounds"])
				t += float(st["r_reload"])
		else:
			t += 2.2 + 40.0 / float(st["speed"]) + 0.75 + float(st["back"]) + float(st["reload"])
	if hp <= 0.0:
		state.add_creature(c["id"], reward(c, st, bal))
		hunted += reward(c, st, bal)
	return t


## Кто приплыл раньше срока, тот приносит меньше. Чем сильнее чудище, тем щедрее: приходят они редко.
static func reward(c: Dictionary, s: Dictionary, b: Dictionary) -> int:
	var early: float = pow(float(b["guests"]["early_pay"]), maxi(int(c["tier"]) - int(s["tier"]), 0))
	return roundi(float(c["reward"]) * early * float(b["economy"]["hunt_k"]) * (1.0 + float(b["economy"]["hunt_tier"]) * mini(int(c["tier"]), int(s["tier"]))) * float(s["scrap_k"]) * (1.0 + 0.045 * float(s["beyond"])))


func _fish() -> float:
	var f: Dictionary = bal["fishing"]
	var t: float = (float(f["bite_min"]) + (rng.randf() + rng.randf() + rng.randf()) / 3.0 * (float(f["bite_max"]) - float(f["bite_min"])) * 0.8) * float(st["bite"])
	var r: Dictionary = table.roll(phase(), float(st["fish_rare"]), [], "rod", st, state.collection)
	var fight: FishFight = FishFight.new(r["kg"], st["zone"], st["fish_speed"], f, rng.randf() * TAU)
	var hold: bool = true
	while not fight.step(0.1, hold) and fight.seconds < 200.0:
		# Человек реагирует с опозданием: меняет решение раз в четверть секунды.
		if fmod(fight.seconds, 0.3) < 0.1:
			hold = fight.tension < lerpf(fight.lo, fight.hi, 0.62)
	_take(r, float(st["dock_k"]))
	return t * ACTIVE + fight.seconds + 5.0
