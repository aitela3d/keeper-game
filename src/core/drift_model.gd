class_name DriftModel
extends RefCounted
## Когда появляется следующий предмет.

var _cfg: Dictionary
var _rng: RandomNumberGenerator
var _next: float = 0.0
var _empty: float = 0.0
## Погода и улучшения: во сколько раз реже появляются предметы.
var supply: float = 1.0


func _init(drift: Dictionary, rng: RandomNumberGenerator) -> void:
	_cfg = drift
	_rng = rng
	_next = _roll()


func _roll() -> float:
	return _rng.randf_range(_cfg["interval_min"], _cfg["interval_max"]) * supply


## Предмет появился вне очереди: отсчёт до следующего начинается заново.
func restart() -> void:
	_next = _roll()
	_empty = 0.0


## true, если пора пустить новый предмет. in_reach: сколько предметов сейчас видно.
func step(seconds: float, in_reach: int) -> bool:
	_empty = _empty + seconds if in_reach == 0 else 0.0
	_next -= seconds
	if in_reach >= int(_cfg["max_visible"]):
		_next = maxf(_next, 1.0)
		return false
	if _next <= 0.0 or _empty > float(_cfg["max_empty_seconds"]) * 0.4:
		_next = _roll()
		_empty = 0.0
		return true
	return false

