class_name DayClock
extends RefCounted
## Сутки: рассвет, день, закат, ночь. Время хранится в игровых минутах цикла.

const PHASES: Array[String] = ["dawn", "day", "dusk", "night"]

var minutes: float = 0.0
var day_index: int = 0
## Во сколько раз цикл быстрее базового: 60 минут = 1.0, 30 минут = 2.0.
var speed: float = 1.0

var _len: Dictionary = {}
var _cycle: float = 60.0


func _init(cfg: Dictionary) -> void:
	_cycle = cfg["cycle_minutes"]
	for p: String in PHASES:
		_len[p] = float(cfg[p])
	minutes = phase_start("dusk") - float(cfg["first_day_minutes_left"])


func phase_start(phase: String) -> float:
	var acc: float = 0.0
	for p: String in PHASES:
		if p == phase:
			return acc
		acc += _len[p]
	return 0.0


func phase() -> String:
	var acc: float = 0.0
	for p: String in PHASES:
		acc += _len[p]
		if minutes < acc:
			return p
	return "night"


## Доля пройденной части суток внутри текущей фазы, 0..1.
func phase_progress() -> float:
	var p: String = phase()
	return clampf((minutes - phase_start(p)) / float(_len[p]), 0.0, 1.0)


## Сколько настоящих секунд осталось до конца этой части суток.
func phase_left() -> float:
	var p: String = phase()
	return maxf(phase_start(p) + float(_len[p]) - minutes, 0.0) * 60.0 / speed


func advance(seconds: float) -> void:
	minutes += maxf(seconds, 0.0) / 60.0 * speed
	while minutes >= _cycle:
		minutes -= _cycle
		day_index += 1


## Сон до ближайшего рассвета или заката. Возвращает фазу, в которой игрок проснулся.
func sleep() -> String:
	var dusk: float = phase_start("dusk")
	if minutes < dusk:
		minutes = dusk
		return "dusk"
	minutes = 0.0
	day_index += 1
	return "dawn"


## 0 днём, 1 глубокой ночью, плавно на рассвете и закате.
func night_amount() -> float:
	match phase():
		"day":
			return 0.0
		"dusk":
			return smoothstep(0.35, 1.0, phase_progress())
		"dawn":
			return 1.0 - smoothstep(0.0, 0.6, phase_progress())
	return 1.0
