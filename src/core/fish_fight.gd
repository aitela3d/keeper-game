class_name FishFight
extends RefCounted
## Вываживание: держать мышь, чтобы мотать, отпускать, чтобы дать слабину. Рыба не срывается никогда.

var tension: float = 0.3
## Сколько лески ещё за бортом, 1 в начале и 0 у причала.
var left: float = 1.0
var lo: float = 0.3
var hi: float = 0.7
var surge: float = 0.0
var seconds: float = 0.0
## Вне зоны слишком сильно: леска проскальзывает.
var slipping: bool = false
## Леска ни разу не проскальзывала.
var clean: bool = true

var _need: float
var _speed: float
var _pull: float
var _phase: float


func _init(kg: float, zone: float, speed: float, cfg: Dictionary, seed_k: float) -> void:
	lo = 0.56 - zone * 0.55
	hi = 0.56 + zone * 0.45
	_speed = speed
	_need = float(cfg["fight_base"]) + float(cfg["fight_log"]) * log(1.0 + kg) / log(10.0)
	_pull = clampf(0.25 + 0.16 * log(1.0 + kg) / log(10.0), 0.25, 0.75)
	_phase = seed_k


## Возвращает true, когда рыба у причала.
func step(delta: float, hold: bool) -> bool:
	seconds += delta
	# Рыба то тянет, то отдыхает, к концу устаёт.
	surge = maxf(0.0, sin(seconds * 0.9 + _phase) + 0.6 * sin(seconds * 2.3 + _phase * 2.0)) * (0.45 + 0.55 * left)
	var want: float = (0.62 + _pull * (0.25 + 0.55 * surge)) if hold else (0.04 + _pull * 0.45 * surge)
	tension = move_toward(tension, clampf(want, 0.0, 1.0), delta * (0.62 if hold else 0.85))
	slipping = tension > hi
	clean = clean and not slipping
	if tension >= lo and tension <= hi:
		left -= delta * _speed / _need
	elif slipping:
		left = minf(left + delta * 0.25 * _speed / _need, 1.0)
	return left <= 0.0
