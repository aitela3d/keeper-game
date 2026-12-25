class_name EventsModel
extends RefCounted
## Редкие события: приходят раз в несколько игровых суток, сначала те, которых смотритель ещё не видел.

signal began(e: Dictionary)
signal ended(e: Dictionary)

var active: Dictionary = {}
## Сила события 0..1: плавно растёт в начале и гаснет в конце.
var k: float = 0.0
## Секунд игры до следующего.
var wait: float = 0.0
## Событие выбрано и ждёт своей погоды.
var chosen: Dictionary = {}

var _cfg: Dictionary
var _list: Array[Dictionary] = []
var _rng: RandomNumberGenerator
var _left: float = 0.0
## Секунд с конца прошлого события в этот запуск.
var _since: float = INF

const REST: float = 600.0
## Запас на смену погоды перед событием, секунд.
const LEAD: float = 100.0


func _init(cfg: Dictionary, more: Array, rng: RandomNumberGenerator, saved_wait: float = -1.0) -> void:
	_cfg = cfg
	_rng = rng
	for e: Dictionary in (cfg["events"] as Array) + more:
		_list.append(e)
	wait = saved_wait if saved_wait >= 0.0 else _span("first_hours")


func all() -> Array[Dictionary]:
	return _list


func _span(key: String) -> float:
	return _rng.randf_range(_cfg[key][0], _cfg[key][1]) * 3600.0


## Успеет ли событие до конца своей части суток. left: сколько секунд до её конца.
func _fits(e: Dictionary, phase: String, left: float) -> bool:
	var time: Array = e["time"]
	return time.has(phase) and (time.size() > 1 or left >= float(e["secs"][0]) + LEAD)


## Событие, которое к этому часу игры уже пора увидеть (by), а его ещё не было.
func _overdue(phase: String, seen: Dictionary, hours: float, left: float) -> Dictionary:
	if _since < REST:
		return {}
	for e: Dictionary in _list:
		if e.has("by") and hours >= float(e["by"]) and not seen.has(e["id"]) and _fits(e, phase, left):
			return e
	return {}


## Чему сейчас время. seen: id -> сколько раз уже было.
func choose(phase: String, seen: Dictionary, hours: float, left: float = INF) -> Dictionary:
	var pool: Array[Dictionary] = []
	var total: float = 0.0
	for e: Dictionary in _list:
		if not _fits(e, phase, left) or hours < float(e.get("after", 0.0)):
			continue
		pool.append(e)
		total += _weight(e, seen)
	if pool.is_empty():
		return {}
	var r: float = _rng.randf() * total
	for e: Dictionary in pool:
		r -= _weight(e, seen)
		if r <= 0.0:
			return e
	return pool[-1]


## Виденное повторяется, только когда непохожих больше нет.
func _weight(e: Dictionary, seen: Dictionary) -> float:
	return float(e["weight"]) * pow(0.04, mini(int(seen.get(e["id"], 0)), 4))


## Шаг времени. Погоду под событие меняет плавно, в конце возвращает её обычный ход.
func advance(delta: float, phase: String, weather: WeatherModel, seen: Dictionary, hours: float, left: float = INF) -> void:
	if not active.is_empty():
		_left -= delta
		var fade: float = float(active["fade"])
		k = clampf(minf(k + delta / fade, _left / fade), 0.0, 1.0)
		if _left <= 0.0:
			var was: Dictionary = active
			active = {}
			k = 0.0
			_since = 0.0
			wait = _span("gap_hours")
			ended.emit(was)
		return
	_since += delta
	if chosen.is_empty():
		wait -= delta
		chosen = _overdue(phase, seen, hours, left)
		if chosen.is_empty() and wait > 0.0:
			return
		if chosen.is_empty():
			chosen = choose(phase, seen, hours, left)
		if chosen.is_empty():
			wait = 60.0
			return
		if weather.target != str(chosen["weather"]):
			weather.change_to(chosen["weather"])
	# Пока погода меняется, часть суток могла закончиться: тогда выбираем заново.
	if not (chosen["time"] as Array).has(phase):
		chosen = {}
		wait = 45.0
		return
	if weather.target == str(chosen["weather"]) and weather.share(chosen["weather"]) > 0.6:
		start(chosen, weather)


func start(e: Dictionary, weather: WeatherModel) -> void:
	active = e
	chosen = {}
	k = 0.0
	_left = _rng.randf_range(e["secs"][0], e["secs"][1])
	weather.hold_left = maxf(weather.hold_left, _left + 30.0)
	began.emit(e)


## Сон перенёс в другую часть суток: ночное явление днём не продолжается.
func slept(phase: String) -> void:
	if not active.is_empty() and not active.has("act") and not (active["time"] as Array).has(phase):
		_left = 0.0


func value(key: String, usual: float) -> float:
	return lerpf(usual, float(active.get(key, usual)), k) if not active.is_empty() else usual


func loot(group: String) -> float:
	return lerpf(1.0, float((active.get("loot", {}) as Dictionary).get(group, 1.0)), k) if not active.is_empty() else 1.0
