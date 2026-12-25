class_name Sound
extends Node3D
## Звук: шины с отдельными ползунками, позиционные эффекты, слои моря и погоды, музыка.

const DIR: String = "res://assets/audio/"
const LOOPS: Array[String] = ["sea", "sea_low", "sea_near", "wind", "rain", "rain_roof", "lamp_hum", "winch", "rope_tension", "creak", "reel", "line", "hoist", "gale", "storm_sea"]

var _bank: Dictionary = {}
var _loops: Dictionary = {}
var _pool: Array[AudioStreamPlayer3D] = []
## Отдельные проигрыватели для голосов чудищ: шаги и выстрелы не обрывают долгий крик.
var _throats: Array[AudioStreamPlayer3D] = []
var _called: Dictionary = {}
var _next: int = 0
var _last: Dictionary = {}
var _left: bool = false
var _music: AudioStreamPlayer
## Уходящая мелодия дозвучивает здесь, пока новая набирает громкость.
var _tail: AudioStreamPlayer
var _tail_db: float = 0.0
## Музыка особых минут: "" обычная, deep большое рядом или шторм, light редкое событие.
var mood: String = ""
var _moods: Dictionary = {}
var _mood_hold: float = 0.0
var _track: int = -1
## Выравнивает громкость четырёх вариантов музыки.
var _gain: float = 0.0
const GAINS: Array[float] = [0.0, 0.0, -3.0, -2.5]
var _muffle: AudioEffectLowPassFilter
var _indoors: float = 0.0
var _hush: float = 0.0
var _hush_to: float = 0.0
var _deep: bool = false
var _creak_left: float = 6.0
## Пока зовёт чудище, море и музыка чуть отступают.
var _hear: float = 0.0
var _hear_left: float = 0.0
## Зовы из темноты, когда никого не видно.
var _lone_left: float = 90.0
var _turn_left: float = 360.0
var _resting: bool = false


func _ready() -> void:
	for b: String in ["Music", "Ambient", "Effects", "Creatures", "Interface"]:
		if AudioServer.get_bus_index(b) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, b)
			AudioServer.set_bus_send(AudioServer.bus_count - 1, "Master")
	# Игра могла начаться заново без перезапуска: эффекты прежнего раза снимаются.
	for i: int in AudioServer.bus_count:
		while AudioServer.get_bus_effect_count(i) > 0:
			AudioServer.remove_bus_effect(i, 0)
	_muffle = AudioEffectLowPassFilter.new()
	_muffle.cutoff_hz = 20000.0
	AudioServer.add_bus_effect(AudioServer.get_bus_index("Ambient"), _muffle)
	var lim: AudioEffectHardLimiter = AudioEffectHardLimiter.new()
	lim.ceiling_db = -0.8
	AudioServer.add_bus_effect(0, lim)
	for f: String in ResourceLoader.list_directory(DIR):
		if f.ends_with(".wav") or f.ends_with(".ogg"):
			var s: AudioStream = load(DIR + f)
			var id: String = f.get_basename()
			var k: int = id.rfind("_")
			if k > 0 and id.substr(k + 1).is_valid_int():
				_push(id.substr(0, k), s)
			else:
				_push(id, s)
	for i: int in 18:
		var p: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
		p.bus = "Effects"
		p.max_distance = 400.0
		p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
		p.attenuation_filter_cutoff_hz = 9000.0
		add_child(p)
		(_pool if i < 14 else _throats).append(p)
	for id: String in LOOPS:
		if not _bank.has(id):
			continue
		var l: AudioStreamPlayer = AudioStreamPlayer.new()
		l.stream = _bank[id][0]
		if l.stream is AudioStreamWAV:
			(l.stream as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD
			(l.stream as AudioStreamWAV).loop_end = roundi((l.stream as AudioStreamWAV).get_length() * (l.stream as AudioStreamWAV).mix_rate)
		elif l.stream is AudioStreamOggVorbis:
			(l.stream as AudioStreamOggVorbis).loop = true
		l.bus = "Effects" if id in ["winch", "rope_tension", "lamp_hum", "reel", "line", "hoist"] else "Ambient"
		l.volume_db = -80.0
		add_child(l)
		l.play()
		_loops[id] = l
	_music = AudioStreamPlayer.new()
	_music.bus = "Music"
	_music.volume_db = -60.0
	add_child(_music)
	_tail = AudioStreamPlayer.new()
	_tail.bus = "Music"
	add_child(_tail)
	for id: String in ["deep", "light"]:
		var m: AudioStreamPlayer = AudioStreamPlayer.new()
		m.stream = _bank["mood_" + id][0]
		(m.stream as AudioStreamOggVorbis).loop = true
		m.bus = "Music"
		m.volume_db = -60.0
		add_child(m)
		_moods[id] = m
	_choose_music()


func _push(id: String, s: AudioStream) -> void:
	if not _bank.has(id):
		_bank[id] = []
	(_bank[id] as Array).append(s)


func volumes() -> void:
	if _music:
		_choose_music()
	for pair: Array in [["Master", "vol_master"], ["Music", "vol_music"], ["Ambient", "vol_ambient"], ["Effects", "vol_effects"], ["Creatures", "vol_creatures"], ["Interface", "vol_ui"]]:
		var v: float = Settings.num(pair[1])
		var i: int = AudioServer.get_bus_index(pair[0])
		AudioServer.set_bus_volume_db(i, linear_to_db(maxf(v * v, 0.0001)))
		AudioServer.set_bus_mute(i, v < 0.01)


func play(id: String, at: Vector3, db: float, pitch_spread: float = 0.06, unit: float = 9.0, by: AudioStreamPlayer3D = null, bus: StringName = &"Effects") -> void:
	if not _bank.has(id):
		return
	var set_of: Array = _bank[id]
	var p: AudioStreamPlayer3D = by
	if p == null:
		p = _pool[_next]
		_next = (_next + 1) % _pool.size()
	# Одна и та же запись не звучит дважды подряд.
	var n: int = randi() % set_of.size()
	if set_of.size() > 1 and n == int(_last.get(id, -1)):
		n = (n + 1 + randi() % (set_of.size() - 1)) % set_of.size()
	_last[id] = n
	p.stream = set_of[n]
	p.bus = bus
	p.global_position = at
	p.volume_db = db
	p.unit_size = unit
	p.pitch_scale = 1.0 + randf_range(-pitch_spread, pitch_spread)
	p.play()


## Голос чудища: своя громкость в настройках. Шаги и плеск остаются тихими.
func voice(id: String, at: Vector3, volume: float) -> void:
	var cry: bool = not id.ends_with("_step") and not id.ends_with("_stroke")
	if not cry:
		play(id, at, linear_to_db(volume) + 1.0, 0.05, 34.0, null, &"Creatures")
		return
	# Один и тот же голос не накладывается сам на себя. Боль и гибель слышны всегда.
	var now: float = Time.get_ticks_msec() / 1000.0
	var must: bool = id.ends_with("_hurt") or id.ends_with("_death") or id.ends_with("_turn")
	if not must and now - float(_called.get(id, -99.0)) < 8.5:
		return
	_called[id] = now
	play(id, at, linear_to_db(volume) + (4.0 if id.ends_with("_far") else 2.0), 0.07, 40.0, _throat(must), &"Creatures")
	_hear_left = 4.5 if id.ends_with("_far") else 3.2


## Свободное горло. Если заняты все, уступает то, что звучит дольше всех.
func _throat(must: bool) -> AudioStreamPlayer3D:
	var old: AudioStreamPlayer3D = _throats[0]
	for p: AudioStreamPlayer3D in _throats:
		if not p.playing:
			return p
		if p.get_playback_position() > old.get_playback_position():
			old = p
	return old if must else _throats[randi() % _throats.size()]


## Ночью и в густом тумане издали изредка кто-то отзывается. Никто при этом не приходит.
func _lone(delta: float, m: Node) -> void:
	if m.sandbox:
		return
	var dark: float = maxf(m.clock.night_amount(), m.weather.share("fog"))
	_lone_left -= delta * dark
	if _lone_left > 0.0 or not m.harpoon.creatures.is_empty():
		return
	var g: Dictionary = Data.balance["guests"]
	_lone_left = randf_range(float(g["lone_min"]), float(g["lone_max"]))
	var far: Array = Data.creatures.filter(func(c: Dictionary) -> bool: return not c.get("silent", false)).map(func(c: Dictionary) -> String: return str(c["voice"]) + "_far")
	var a: float = randf() * TAU
	play(far[randi() % far.size()], m.player.global_position + Vector3(cos(a), 0.05, sin(a)) * 110.0, -2.0, 0.09, 55.0, _throat(false), &"Creatures")


## Отдельный накат то с одной стороны, то с другой, через неровные паузы.
var _roll_left: float = 6.0
func _rolls(delta: float, at: Vector3, high: float, k: float) -> void:
	_roll_left -= delta
	if _roll_left > 0.0:
		return
	_roll_left = randf_range(5.0, 19.0)
	var a: float = randf() * TAU
	play("roll", Vector3(at.x + cos(a) * randf_range(9.0, 26.0), 0.0, at.z + sin(a) * randf_range(9.0, 26.0)), linear_to_db(maxf(k * randf_range(0.18, 0.5) * (1.0 - 0.4 * high), 0.001)), 0.14, 16.0, null, &"Ambient")


## Волна бьёт в опору. Не каждая: подряд они звучали как метроном.
var _hit_left: float = 0.0
func wave_hit(at: Vector3, force: float) -> void:
	var now: float = Time.get_ticks_msec() / 1000.0
	if now < _hit_left:
		return
	_hit_left = now + randf_range(3.0, 11.0) / clampf(force, 0.6, 1.4)
	play("wave_hit", at, -10.0 + 7.0 * force + randf_range(-3.0, 1.0), 0.16, 14.0, null, &"Ambient")


func step(surface: String, wet: bool, running: bool) -> void:
	var cam: Camera3D = get_viewport().get_camera_3d()
	if cam == null:
		return
	# Левая и правая нога чуть в стороне, каждый шаг немного другой по силе и высоте.
	_left = not _left
	var foot: Vector3 = cam.global_position - Vector3.UP * 1.4 + cam.global_basis.x * (-0.16 if _left else 0.16)
	play("step_" + surface, foot, (-7.5 if running else -11.5) + (2.0 if surface == "iron" else 0.0) + randf_range(-2.0, 1.0), 0.045, 6.0)
	if wet:
		play("step_wet", cam.global_position - Vector3.UP * 1.4, -20.0, 0.12, 6.0)


## Мелодии по очереди: песня, короткая тишина, следующая. Или одна выбранная.
func _choose_music() -> void:
	if Settings.values["music_turns"]:
		if _track < 0 or _track > 3:
			_turn_left = float(Data.balance["music"]["turn_minutes"]) * 60.0
			music(randi() % 4)
	else:
		music(int(Settings.values["music_track"]))


func _turns(delta: float) -> void:
	if not Settings.values["music_turns"] or _deep:
		return
	_turn_left -= delta
	if _turn_left > 0.0:
		return
	if not _resting:
		_resting = true
		_turn_left = float(Data.balance["music"]["fade_seconds"]) + float(Data.balance["music"]["rest_seconds"])
	else:
		_resting = false
		_turn_left = float(Data.balance["music"]["turn_minutes"]) * 60.0
		music((_track + 1 + randi() % 2) % 4)


func music(i: int) -> void:
	_resting = false
	if i == _track:
		return
	_track = i
	var id: String = "music%d" % (i + 1)
	if _music.playing and _music.volume_db > -50.0:
		var free: AudioStreamPlayer = _tail
		_tail = _music
		_tail_db = _tail.volume_db
		_music = free
		_music.stop()
	_music.volume_db = -60.0
	if not _bank.has(id):
		_music.stop()
		return
	var s: AudioStream = _bank[id][0]
	if s is AudioStreamWAV:
		(s as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD
		(s as AudioStreamWAV).loop_end = roundi(s.get_length() * (s as AudioStreamWAV).mix_rate)
	_gain = GAINS[i]
	_music.stream = s
	_music.play()


## Пауза приглушает мир, потеря окна убирает и музыку.
func hush(on: bool, deep: bool = false) -> void:
	_hush_to = 1.0 if on else 0.0
	_deep = deep and on


func _process(delta: float) -> void:
	_hush = move_toward(_hush, _hush_to, delta * 2.5)
	for id: String in _loops:
		(_loops[id] as AudioStreamPlayer).stream_paused = _hush > 0.98
	_mix_music(delta)
	_turns(delta)
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(Settings.num("vol_master") ** 2 * (1.0 - 0.6 * _hush), 0.0001)))
	_hear_left = maxf(_hear_left - delta, 0.0)
	_hear = move_toward(_hear, 1.0 if _hear_left > 0.0 else 0.0, delta * (1.6 if _hear_left > 0.0 else 0.5))
	for pair: Array in [["Ambient", "vol_ambient", 0.25], ["Music", "vol_music", 0.25]]:
		AudioServer.set_bus_volume_db(AudioServer.get_bus_index(pair[0]), linear_to_db(maxf(Settings.num(pair[1]) ** 2 * (1.0 - float(pair[2]) * _hear), 0.0001)))


## Все переходы музыки идут по одной плавной кривой, обрывов нет.
func _mix_music(delta: float) -> void:
	var special: bool = mood != "" and not _deep and Settings.values["music_turns"]
	var quiet: bool = _deep or _resting or special
	_music.volume_db = _toward(_music.volume_db, -60.0 if quiet else _gain, delta * (3.0 if _deep else 1.0))
	if _tail.playing:
		_tail_db = _toward(_tail_db, -60.0, delta)
		_tail.volume_db = _tail_db
		if _tail_db < -48.0:
			_tail.stop()
	for id: String in _moods:
		var m: AudioStreamPlayer = _moods[id]
		m.volume_db = _toward(m.volume_db, 0.0 if special and id == mood else -60.0, delta * (3.0 if _deep else 1.0))
		if m.volume_db > -48.0 and not m.playing:
			m.play()
		elif m.volume_db < -52.0 and m.playing:
			m.stop()


## Громкость меняется ровно на слух: линейно по силе звука, полный ход за fade_seconds.
static func _toward(db: float, to: float, delta: float) -> float:
	var v: float = move_toward(db_to_linear(db), db_to_linear(to), delta / float(Data.balance["music"]["fade_seconds"]))
	return linear_to_db(maxf(v, 0.001))


## Настроение держится не меньше полминуты, чтобы музыка не дёргалась.
func feel(want: String, delta: float) -> void:
	_mood_hold -= delta
	if want == mood:
		if want != "":
			_mood_hold = 30.0
	elif _mood_hold <= 0.0 or want != "":
		mood = want
		_mood_hold = 30.0 if want != "" else 0.0


func _loop(id: String, v: float, delta: float, pitch: float = 1.0) -> void:
	if not _loops.has(id):
		return
	var l: AudioStreamPlayer = _loops[id]
	var now: float = db_to_linear(l.volume_db)
	l.volume_db = linear_to_db(maxf(lerpf(now, v, 1.0 - exp(-delta * 7.0)), 0.00001))
	l.pitch_scale = lerpf(l.pitch_scale, pitch, 1.0 - exp(-delta * 8.0))


func tick(delta: float, m: Node) -> void:
	var big: bool = m.harpoon.creatures.any(func(c: Creature) -> bool: return c.data.get("giant", false) and not c.dying and not c.leaving)
	var event: bool = not m.events.model.active.is_empty() and m.events.model.k > 0.25
	feel("light" if event else ("deep" if big or (m.atmosphere.gale > 0.75 and m.clock.night_amount() > 0.5) else ""), delta)
	var player: Player = m.player
	var gun: Harpoon = m.gun
	var y: float = player.global_position.y
	_indoors = move_toward(_indoors, m.indoors(), delta * 1.6)
	_muffle.cutoff_hz = lerpf(20000.0, 900.0, pow(_indoors, 0.45))
	var out: float = 1.0 - 0.62 * _indoors
	var high: float = clampf((y - 2.0) / 22.0, 0.0, 1.0)
	var state: float = m.atmosphere.sea_state
	# Снег и густой туман глушат даль, шторм заменяет ровный шум валами и воем.
	var still: float = (1.0 - 0.35 * m.atmosphere.snow - 0.25 * m.weather.share("fog")) * (1.0 - m.events.model.value("hush", 0.0))
	var rage: float = smoothstep(1.15, 1.8, state)
	var calm: float = minf(state, 1.3) * still
	# Две записи моря сменяют друг друга, зыбь то сильнее, то почти стихает: ровного гула нет.
	var t: float = m.state.played_seconds
	var turn: float = 0.5 + 0.5 * sin(t * 0.041 + 1.3 * sin(t * 0.017))
	var breath: float = 0.72 + 0.28 * sin(t * 0.083 + 2.0 * sin(t * 0.029))
	var bed: float = (0.27 - 0.09 * high) * calm * (1.0 - 0.45 * rage) * out * breath
	_loop("sea", bed * sqrt(turn), delta, 1.0 + 0.04 * sin(t * 0.023))
	_loop("sea_low", bed * 1.3 * sqrt(1.0 - turn), delta, 1.0 + 0.05 * sin(t * 0.031 + 2.0))
	_loop("sea_near", (1.0 - high) * 0.26 * calm * out * (0.75 + 0.25 * sin(t * 0.061)), delta)
	_loop("storm_sea", (0.40 - 0.10 * high) * rage * out * (0.8 + 0.2 * sin(t * 0.11)), delta, 1.0 + 0.04 * sin(t * 0.037))
	_rolls(delta, player.global_position, high, calm * out)
	_loop("gale", (0.18 + 0.18 * high) * smoothstep(0.4, 1.0, m.atmosphere.gale) * lerpf(1.0, 0.62, _indoors), delta, 1.0 + 0.06 * sin(m.state.played_seconds * 0.09))
	_loop("wind", (0.10 + 0.17 * high + 0.34 * m.atmosphere.gale * (1.0 - 0.5 * rage)) * out * still, delta, 1.0 + 0.05 * sin(m.state.played_seconds * 0.13))
	var r: float = m.atmosphere.rain
	_loop("rain", r * 0.42 * (1.0 - _indoors), delta)
	_loop("rain_roof", r * 0.36 * _indoors, delta)
	var near_lamp: float = clampf((y - 17.0) / 7.0, 0.0, 1.0)
	_loop("lamp_hum", m.lamp.power * 0.13 * near_lamp, delta, 0.72 + 0.28 * m.lamp.power)
	_loop("winch", gun.winch * (0.34 if gun.phase == Harpoon.REEL else 0.20), delta, (0.86 + 0.16 * sin(m.state.played_seconds * 5.1) * gun.tension) * (1.0 if gun.phase == Harpoon.REEL else 1.35) * lerpf(0.75, 1.0, clampf(gun.winch, 0.0, 1.0)))
	_loop("rope_tension", gun.tension * 0.22 if gun.phase == Harpoon.REEL else 0.0, delta, 0.8 + 0.35 * gun.tension)
	_loop("creak", gun.turning() * 0.09 if m.at_gun else 0.0, delta, 0.8 + 0.2 * gun.turning())
	var rod: Rod = m.rod
	var fight: bool = rod.phase == Rod.FIGHT
	_loop("reel", 0.30 if fight and rod.hold and not rod.fight.slipping else (0.16 if rod.phase == Rod.WIND else 0.0), delta, 0.9 + 0.3 * (rod.fight.tension if fight else 0.0))
	_loop("line", (0.10 + 0.30 * rod.fight.tension + (0.25 if rod.fight.slipping else 0.0)) if fight else 0.0, delta, 0.8 + 0.5 * (rod.fight.tension if fight else 0.0))
	var by_lift: float = clampf(1.0 - player.global_position.distance_to(m.dock.lift_at()) / 22.0, 0.0, 1.0)
	_loop("hoist", (0.42 * float(m.dock.moving > 0.02) + 0.14 * m.dock.crane_busy) * by_lift, delta, 0.85 + 0.12 * m.dock.moving)
	_lone(delta, m)
	_creak_left -= delta
	if _creak_left < 0.0:
		_creak_left = randf_range(7.0, 19.0)
		play("groan", player.global_position + Vector3(randf_range(-9, 9), -6, randf_range(-9, 9)), -13.0, 0.15, 12.0)
