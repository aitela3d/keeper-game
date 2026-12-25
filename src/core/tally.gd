class_name Tally
extends RefCounted
## Счётчики для достижений и рекордов. Только растут; то, что сбивается (серия, ночь), лежит в полях *_now.

var s: GameState
## Чем закончился прошлый выстрел из гарпуна.
var _open: bool = false
var _night: int = -1
var _lamp_lo: int = 9
var _lamp_hi: int = -1


func _init(state: GameState) -> void:
	s = state


func shot() -> void:
	if _open:
		s.stats["streak_now"] = 0.0
	_open = true
	s.bump("shots")


func hit() -> void:
	if not _open:
		return
	_open = false
	s.bump("hits")
	s.bump("streak_now")
	s.peak("streak", s.stat("streak_now"))


## Попадание из любого оружия в любую цель, метры от ствола. gun: гарпун, для него отдельный рекорд.
func far(meters: float, gun: bool) -> void:
	s.peak("far", meters)
	if gun:
		s.records["shot_m"] = maxf(s.records["shot_m"], meters)


## Любая добыча, поднятая своими руками. night: номер ночи или -1 днём. weather: главная погода.
func caught(roll: Dictionary, by_gun: bool, night: int, weather: String) -> void:
	if by_gun:
		s.peak("gun_kg", float(roll["kg"]))
		if int(roll["condition"]) == 3:
			s.bump("mint")
		s.bump("same_now", 1.0 if str(s.stats.get("same_id", "")) == str(roll["id"]) else 1.0 - s.stat("same_now"))
		s.stats["same_id"] = roll["id"]
		s.peak("same", s.stat("same_now"))
		if weather == "fog":
			s.bump("in_fog")
	if night >= 0:
		if int(s.stat("night_no")) != night + 1:
			s.stats["night_no"] = float(night + 1)
			s.stats["night_now"] = 0.0
		s.bump("night_now")
		s.peak("best_night", s.stat("night_now"))


func fish(roll: Dictionary, clean: bool, night: bool, weather: String) -> void:
	s.bump("rod_fish")
	s.peak("fish_kg", float(roll["kg"]))
	if clean:
		s.bump("clean")
	if night:
		s.bump("night_fish")
	if weather in ["rain", "storm"]:
		s.bump("rain_fish")


## how: gun или rifle. hits: сколько попаданий понадобилось.
func beast(how: String, hits: int, weather: String) -> void:
	s.bump(how + "_kills")
	if hits <= 1:
		s.bump("one_shot")
	if weather == "storm":
		s.bump("storm_kills")


func watch(clock: DayClock, weather: String) -> void:
	var dusk: float = clock.phase_start("dusk")
	if clock.phase() == "dusk" and clock.minutes - dusk < 1.0:
		s.bump("watch_quick")
	if clock.phase() == "day" and dusk - clock.minutes < 1.5:
		s.bump("watch_late")
	if weather == "storm":
		s.bump("watch_storm")
	var seen: Dictionary = s.stats.get("watch_in", {})
	seen[weather] = int(seen.get(weather, 0)) + 1
	s.stats["watch_in"] = seen


## Каждый кадр: ночь под одним светом, лестница, шторм на галерее.
func live(delta: float, clock: DayClock, lamp: int, up: float, storm: bool, gallery: bool) -> void:
	if up > 0.0:
		s.bump("climb", up)
	if storm and gallery:
		s.bump("storm_sec", delta)
	var phase: String = clock.phase()
	if phase == "night":
		if _night != clock.day_index and clock.phase_progress() < 0.05:
			_night = clock.day_index
			_lamp_lo = lamp
			_lamp_hi = lamp
		_lamp_lo = mini(_lamp_lo, lamp)
		_lamp_hi = maxi(_lamp_hi, lamp)
	elif _night >= 0:
		if phase == "dawn":
			if _lamp_lo == 2:
				s.bump("full_night")
			elif _lamp_hi == 0:
				s.bump("dark_night")
		_night = -1


## Проспанная ночь не считается прожитой под лампой.
func slept() -> void:
	_night = -1
	s.bump("slept")
