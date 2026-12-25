class_name WeatherModel
extends RefCounted
## Погода меняется раз в 5–10 минут с плавным переходом, все виды примерно поровну. Наружу отдаёт доли каждого вида.

var current: String
var target: String
var blend: float = 1.0
var hold_left: float = 0.0
## Секунд без каждого вида погоды. К давно не бывавшей тянет сильнее.
var away: Dictionary = {}

var _cfg: Dictionary
var _rng: RandomNumberGenerator
var _blend_len: float = 75.0
## Просьба сменить погоду посреди перехода: ждёт его конца, чтобы ничего не пропадало рывком.
var _queued: String = ""


func _init(cfg: Dictionary, rng: RandomNumberGenerator) -> void:
	_cfg = cfg
	_rng = rng
	current = cfg["first"]
	target = current
	hold_left = _roll_hold()


func _roll_hold() -> float:
	return _rng.randf_range(_cfg["min_minutes"], _cfg["max_minutes"]) * 60.0


func types() -> Array:
	return (_cfg["types"] as Dictionary).keys()


func advance(seconds: float) -> void:
	for kind: String in _cfg["types"]:
		away[kind] = float(away.get(kind, 0.0)) + seconds
	away[main_kind()] = 0.0
	if blend < 1.0:
		blend = minf(blend + seconds / _blend_len, 1.0)
		if blend >= 1.0:
			current = target
			if _queued != "":
				change_to(_queued)
		return
	hold_left -= seconds
	if hold_left <= 0.0:
		change_to(_next())


## Чем дольше погоды не было, тем вероятнее придёт она.
func _next() -> String:
	var next: Array = _cfg["types"][current]["next"]
	var total: float = 0.0
	for kind: String in next:
		total += _pull(kind)
	var r: float = _rng.randf() * total
	for kind: String in next:
		r -= _pull(kind)
		if r <= 0.0:
			return kind
	return next[-1]


func _pull(kind: String) -> float:
	return pow(float(away.get(kind, 0.0)) / 60.0 + 1.0, float(_cfg["even"]))


func change_to(kind: String, instantly: bool = false) -> void:
	if instantly:
		current = kind
		target = kind
		blend = 1.0
	elif blend < 1.0:
		_queued = kind if kind != target else ""
		return
	elif kind != current:
		target = kind
		blend = 0.0
		_blend_len = _rng.randf_range(_cfg["blend_seconds_min"], _cfg["blend_seconds_max"])
	_queued = ""
	hold_left = _roll_hold()


## Число из описания погоды с учётом перехода, например bite или supply.
func value(key: String, usual: float) -> float:
	var v: float = 0.0
	for kind: String in ([current, target] if current != target and blend < 1.0 else [current]):
		v += float((_cfg["types"][kind] as Dictionary).get(key, usual)) * share(kind)
	return v


## Во сколько раз чаще сейчас приплывает группа находок.
func loot(group: String) -> float:
	var v: float = 0.0
	for kind: String in ([current, target] if current != target and blend < 1.0 else [current]):
		v += float((_cfg["types"][kind].get("loot", {}) as Dictionary).get(group, 1.0)) * share(kind)
	return v


## Доля вида погоды прямо сейчас, 0..1.
## Погода, которой сейчас больше.
func main_kind() -> String:
	return target if blend > 0.5 else current


func share(kind: String) -> float:
	var k: float = smoothstep(0.0, 1.0, blend)
	var v: float = 0.0
	if kind == current:
		v += 1.0 - k if blend < 1.0 else 1.0
	if kind == target and blend < 1.0:
		v += k
	return v
