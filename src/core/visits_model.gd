class_name VisitsModel
extends RefCounted
## Когда приходят чудища: днём одно, ночью два-три, за сутки не больше четырёх.
## План на ночь или день лежит в сохранении, поэтому перезапуск не зовёт лишних.

## Кого и сколько раз ждать: раздел visits в balance.json.
var _cfg: Dictionary
var _rng: RandomNumberGenerator
## {key: чей план, at: доли ночи или дня, next: какой визит следующий}
var plan: Dictionary
var _hold: float = 0.0


func _init(cfg: Dictionary, rng: RandomNumberGenerator, saved: Dictionary = {}) -> void:
	_cfg = cfg
	_rng = rng
	plan = saved


func _part(phase: String) -> Array:
	return _cfg.get(phase, [])


## Новый план: по одному случайному моменту в каждом промежутке.
func _draw(key: String, phase: String, first: bool) -> void:
	var at: Array = []
	for w: Dictionary in _part(phase):
		at.append(snappedf(_rng.randf_range(w["from"], w["to"]), 0.001))
	if first and not at.is_empty():
		at[0] = float(_cfg["first"])
	plan["key"] = key
	plan["at"] = at
	plan["next"] = 0
	_hold = 0.0


## true, если пора прийти чудищу. progress: доля ночи или дня. level: рычаг лампы. ready: смотритель снаружи и увидит.
## first: ночных ещё не встречали, первое приходит сразу после темноты.
func step(seconds: float, day: int, phase: String, progress: float, level: int, alive: int, ready: bool, first: bool = false) -> bool:
	var windows: Array = _part(phase)
	if windows.is_empty():
		return false
	var key: String = "%d %s" % [day, phase]
	if str(plan.get("key", "")) != key or (plan["at"] as Array).size() != windows.size():
		_draw(key, phase, first)
	var i: int = int(plan["next"])
	while i < windows.size() and progress > float(windows[i]["until"]):
		i += 1
	plan["next"] = i
	if i >= windows.size() or progress < float(plan["at"][i]) or level < int(windows[i]["lever"]) or alive > 0:
		return false
	# Кто был внутри, успевает выйти и осмотреться.
	if not ready:
		_hold = _rng.randf_range(_cfg["wait"][0], _cfg["wait"][1])
		return false
	_hold -= seconds
	if _hold > 0.0:
		return false
	plan["next"] = i + 1
	return true
