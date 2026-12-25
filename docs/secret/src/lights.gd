extends RefCounted
## Кто из дальних огней вышел сегодня и как себя ведёт.

var main: Node
var far: FarLights
var cfg: Array = []
var by_id: Dictionary = {}
var story: Node3D
var _night: int = -99
var _out: Dictionary = {}
var _t: float = 0.0
var _past: PackedFloat32Array = PackedFloat32Array()
var _past_t: float = 0.0
var _walk: float = 0.0
var _rise: float = 0.0


func setup(m: Node, f: FarLights, list: Array) -> void:
	main = m
	far = f
	cfg = list
	for c: Dictionary in cfg:
		var l: Dictionary = far.add(c["size"], Color(c["color"][0], c["color"][1], c["color"][2]))
		l["az"] = deg_to_rad(c["az"])
		l["height"] = float(c["height"])
		by_id[c["id"]] = l


## Рычаг с опозданием: сосед видит нас не сразу.
func _late(delta: float, lag: float) -> float:
	_past_t += delta
	while _past_t >= 0.1:
		_past_t -= 0.1
		_past.append(main.lamp._raw)
		if _past.size() > 60:
			_past.remove_at(0)
	var i: int = maxi(0, _past.size() - 1 - int(lag * 10.0))
	return _past[i] if not _past.is_empty() else main.lamp._raw


func _choose(hours: float) -> void:
	_out = {}
	for c: Dictionary in cfg:
		var h: float = float(hash("%s%d" % [c["id"], _night]) % 1000) / 1000.0
		_out[c["id"]] = hours >= float(c["from"]) and (h < float(c["chance"]) or story.show_every)


func tick(delta: float, hours: float, night: float) -> void:
	_t += delta
	var n: int = WatchModel.number(main.clock)
	if n != _night:
		_night = n
		_choose(hours)
		_walk = deg_to_rad(randf_range(-80.0, 80.0))
		_rise = 0.0
	var late: float = _late(delta, 3.0 if not story.ended() else 0.0)
	var den: float = float(main.atmosphere.now["density"]) / 0.0125
	var w: WeatherModel = main.weather
	var clear: float = smoothstep(0.55, 0.95, night) * clampf(1.45 - 0.42 * den, 0.0, 1.0) * (1.0 - w.share("storm")) * (1.0 - 0.8 * w.share("fog"))
	if str(main.events.model.active.get("id", "")) == "meet":
		clear *= 1.0 - main.events.model.k
	for c: Dictionary in cfg:
		var id: String = c["id"]
		var l: Dictionary = by_id[id]
		var want: float = 1.0 if _out.get(id, false) else 0.0
		match id:
			"a": want *= _neighbour(hours, late)
			"b": want *= _walker(l, delta)
			"c": want *= 0.55
			"d": want *= _counter()
			"e": want *= _riser(l, delta)
		l["power"] = move_toward(float(l["power"]), want, delta * (3.5 if id == "d" else 0.7))
	_pair(by_id["c"])
	var cam: Camera3D = main.get_viewport().get_camera_3d()
	for l: Dictionary in far.list:
		if float(l["power"]) * clear > 0.15 and main.space == "" and (-cam.global_basis.z).angle_to((l["dot"] as Node3D).position - cam.global_position) < deg_to_rad(5.0):
			main.state.bump("far_sec", delta)
			break
	far.show_all(clear, clampf(den, 0.6, 2.4))


## Сосед: до пятого часа просто горит, потом повторяет рычаг.
func _neighbour(hours: float, late: float) -> float:
	if story.dark():
		# Кнопка у него сломана. Каждая наша вахта возвращает немного света.
		var k: float = 0.10 * story.mended()
		return k * float(fmod(_t, 7.0) < 0.5 + 0.6 * k)
	if hours < 5.0:
		return 0.75 + 0.08 * sin(_t * 0.9)
	return 0.05 + 1.15 * late if late > 0.02 else 0.0


func _walker(l: Dictionary, delta: float) -> float:
	var cam: Camera3D = main.get_viewport().get_camera_3d()
	var f: Vector3 = -cam.global_basis.z
	var to: Vector3 = Vector3(sin(_walk), 0.0, -cos(_walk))
	var seen: bool = Vector3(f.x, 0, f.z).normalized().dot(to) > cos(deg_to_rad(9.0)) and absf(f.y) < 0.35
	if not seen:
		_walk = wrapf(_walk + deg_to_rad(0.55) * delta, -PI, PI)
	l["az"] = _walk
	l["height"] = 3.0 + (0.35 * absf(sin(_t * 3.1)) if not seen else 0.0)
	return 0.5


## Двое сходятся, стоят рядом и расходятся. Второй огонь рисуется тем же узлом поочерёдно быстро, глазу видно два.
func _pair(l: Dictionary) -> void:
	if not l.has("mate"):
		l["mate"] = far.add(l["size"], Color(0.86, 0.60, 0.34))
	var u: float = fposmod(_t, 170.0) / 170.0
	var gap: float = deg_to_rad(lerpf(0.55, 11.0, 1.0 - smoothstep(0.12, 0.42, u) + smoothstep(0.62, 0.92, u)))
	var mid: float = deg_to_rad(62.0)
	l["az"] = mid - gap * 0.5
	var m: Dictionary = l["mate"]
	m["az"] = mid + gap * 0.5
	m["height"] = 4.0
	m["power"] = l["power"]


func _counter() -> float:
	var n: int = clampi(main.state.watches, 1, 12)
	var u: float = fposmod(_t, n * 0.9 + 5.0)
	return 0.8 if u < n * 0.9 and fposmod(u, 0.9) < 0.42 else 0.0


func _riser(l: Dictionary, delta: float) -> float:
	_rise = clampf(_rise + delta * (0.16 if main.lamp.level < 2 else -1.4), 0.0, 150.0)
	l["height"] = 26.0 + _rise
	return 0.45 * (1.0 - smoothstep(110.0, 150.0, _rise))
