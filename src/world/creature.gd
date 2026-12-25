class_name Creature
extends Node3D
## Общая часть всех существ: приход, уход, здоровье, попадания. Осанку и повадки задаёт наследник.

signal voiced(id: String, at: Vector3, volume: float)

var data: Dictionary = {}
var hp: float = 100.0
var ocean: Ocean
var fx: Fx
var body: ChainBody
var gone: bool = false
var dying: bool = false
var leaving: bool = false

## Сколько секунд существо здесь.
var age: float = 0.0
## Высота над обычным положением: отрицательная под водой.
var rise: float = -7.5
var fade: float = 1.0
var flinch: float = 0.0
var flinch_dir: Vector3 = Vector3.ZERO
## Насколько тело уже сложилось после последнего удара, 0..1.
var fold: float = 0.0
var seed_k: float = 0.0
## Сколько всего пробудет.
var stay: float = 60.0


func setup(d: Dictionary, sea: Ocean, effects: Fx) -> void:
	data = d
	hp = d["hp"]
	ocean = sea
	fx = effects
	seed_k = randf() * TAU
	stay = float(d["stay_seconds"])
	rise = -float(d.get("depth", 7.5))


func _ready() -> void:
	if data.has("model"):
		body = ChainBody.load_from(data["model"], data.get("look", {}))
		add_child(body)
		for c: int in body.chains.size():
			var p: PackedVector3Array = PackedVector3Array()
			for i: int in body.count(c):
				p.append(position + Vector3.UP * (rise + body.length(c) * i / (body.count(c) - 1.0)))
			body.bend(c, p, Vector3.RIGHT)


func _process(delta: float) -> void:
	age += delta
	_dt = delta
	leaving = leaving or dying or age > stay
	_far_calls()
	flinch = maxf(flinch - delta * 0.55, 0.0)
	if dying:
		fold = minf(fold + delta * 0.42, 1.0)
	_live(delta)
	if body:
		body.push(fade)
		_wet()


## Жизнь за кадр: наследник двигает себя и задаёт точки тела.
func _live(_delta: float) -> void:
	pass


## Где цепочки тела пересекают воду, там пена и тень.
func _wet() -> void:
	if fade > 0.9:
		return
	for c: int in body.chains.size():
		if (body.chains[c]["r"] as Array).is_empty():
			continue
		for i: int in body.count(c) - 1:
			var a: Vector3 = body.point(c, i)
			var b: Vector3 = body.point(c, i + 1)
			var y: float = ocean.height(a.x, a.z)
			if (a.y - y) * (b.y - y) <= 0.0:
				ocean.touch(a.lerp(b, clampf((y - a.y) / (b.y - a.y + 1e-4), 0.0, 1.0)), body.radius(c, i), (1.0 - fade) * float(data.get("foam", 1.0)))


## Обычный подъём из глубины и уход обратно.
func surface(delta: float, up: float = 0.35, down: float = 0.7, gone_at: float = 11.0) -> void:
	fade = move_toward(fade, 1.0 if leaving and rise < -gone_at * 0.5 else 0.0, delta / 3.0)
	if dying:
		rise -= delta * (0.8 + fold * 3.2)
	elif leaving:
		rise -= delta * down
	else:
		rise = lerpf(rise, 0.0, 1.0 - exp(-delta * up))
	if rise < -gone_at:
		gone = true


## Направление на маяк по воде.
func to_lamp() -> Vector3:
	return -Vector3(position.x, 0, position.z).normalized()


func distance() -> float:
	return Vector2(position.x, position.z).length()


## Куда плывёт и с какой стороны обходит маяк.
var way: Vector3 = Vector3.ZERO
var _round: float = 1.0
var _home: float = 0.0
## Луч маяка: направление по воде и сила. Задаёт игра.
var beam: Vector3 = Vector3.ZERO
var lamp_on: float = 0.0


## Насколько луч сейчас на существе.
func lit() -> float:
	return smoothstep(0.985, 0.998, beam.dot(-to_lamp())) * lamp_on


## Плывёт по дуге вокруг маяка и не уходит из сектора, где появилось.
func cruise(delta: float, speed: float, turn: float = 0.6) -> void:
	var out: Vector3 = -to_lamp()
	var a: float = atan2(position.x, -position.z)
	if way == Vector3.ZERO:
		_home = a
		_round = 1.0 if seed_k > PI else -1.0
		way = Vector3(cos(a), 0, sin(a)) * _round
	var off: float = wrapf(a - _home, -PI, PI)
	if absf(off) > 0.85:
		_round = -signf(off)
	var mid: float = lerpf(float(data["min_radius"]) + 3.0, float(data["max_radius"]) - 6.0, 0.5 + 0.5 * sin(age * 0.06 + seed_k))
	var want: Vector3 = Vector3(cos(a), 0, sin(a)) * _round + out * clampf((mid - distance()) / 9.0, -1.8, 0.9)
	if leaving:
		want = want * 0.3 + out
	var side: Vector3 = way.cross(Vector3.UP)
	var steer: float = clampf(want.normalized().dot(side) * 2.0, -1.0, 1.0) if want.dot(way) > 0.0 else signf((want + out * (mid - distance()) * 0.2).dot(side) + 0.001)
	way = way.rotated(Vector3.UP, -steer * turn * delta).normalized()
	position += way * speed * delta


## Тело тянется за головой: голова в последней точке цепочки, хвост в нулевой.
func follow(p: PackedVector3Array, head: Vector3, length: float) -> PackedVector3Array:
	var n: int = p.size()
	var step: float = length / (n - 1)
	p[n - 1] = head
	for i: int in range(n - 2, -1, -1):
		var d: Vector3 = p[i] - p[i + 1]
		p[i] = p[i + 1] + (d.normalized() if d.length() > 1e-4 else -way) * step
	return p


## Плывущее тело: хвост идёт по следу головы, по телу бежит волна.
var _spines: Dictionary = {}
var _dt: float = 0.0
func snake(c: int, head: Vector3, amp: float, freq: float, waves: float, back: bool = false, keel: float = NAN) -> void:
	var n: int = body.count(c)
	var p: PackedVector3Array = _spines.get(c, PackedVector3Array())
	if p.is_empty():
		for i: int in n:
			p.append(head - way * body.length(c) * (n - 1.0 - i) / (n - 1.0))
	p = follow(p, head, body.length(c))
	if not is_nan(keel):
		# Тело лежит в воде: за головой каждая точка сама находит уровень волны.
		for i: int in n - 1:
			var f: float = i / (n - 1.0)
			p[i].y = lerpf(p[i].y, sea(p[i]) + keel + rise, (1.0 - exp(-_dt * 3.0)) * smoothstep(1.0, 0.55, f))
	_spines[c] = p
	var side: Vector3 = (p[n - 1] - p[0]).cross(Vector3.UP).normalized()
	var out: PackedVector3Array = PackedVector3Array()
	for i: int in n:
		var f: float = i / (n - 1.0)
		out.append(p[i] + side * amp * sin(age * freq + f * waves) * (0.10 + 0.90 * pow(1.0 - f, 1.3)))
	if back:
		out.reverse()
		side = -side
	if fold > 0.0:
		for i: int in n:
			var f: float = i / (n - 1.0)
			out[i] += (Vector3.DOWN * sin(f * PI) * 1.1 + side * sin(f * 7.0) * 0.5) * fold
	body.bend(c, out, side)


## Плавная кривая по точкам [[доля, значение], ...].
static func table(t: Array, u: float) -> float:
	for i: int in t.size() - 1:
		if u <= t[i + 1][0]:
			return lerpf(t[i][1], t[i + 1][1], smoothstep(t[i][0], t[i + 1][0], u))
	return t[-1][1]


## Пена вдоль края большого тела: маленькие пятна вместо одного огромного.
func shore(at: Vector3, size: float = 0.8, foam: float = 0.55) -> void:
	if fade < 0.9:
		ocean.touch(at, size, foam * (1.0 - fade))


func points_of(c: int) -> PackedVector3Array:
	var p: PackedVector3Array = PackedVector3Array()
	for i: int in body.count(c):
		p.append(body.point(c, i))
	return p


## Свободная прядь или щупальце: корень, куда растёт, как сильно и быстро колышется.
func strand(c: int, root: Vector3, dir: Vector3, side: Vector3, wave: float, speed: float, phase: float, curl: float = 0.0, width: float = 1.0) -> void:
	var n: int = body.count(c)
	var step: float = body.length(c) / (n - 1)
	var p: PackedVector3Array = PackedVector3Array([root])
	var up: Vector3 = side.cross(dir).normalized()
	for i: int in n - 1:
		var f: float = (i + 0.5) / (n - 1)
		var a: float = wave * sin(age * speed - f * 3.4 + phase) * (0.25 + f) + flinch * 0.5 * sin(age * 21.0 + phase + f * 5.0) * f
		var b: float = curl * f + wave * 0.6 * cos(age * speed * 0.8 - f * 2.7 + phase * 1.7) * f + fold * 1.6 * f
		p.append(p[i] + (dir + side * a + up * b).normalized() * step)
	body.bend(c, p, side, width)


## Рука или нога из двух частей. Возвращает, куда дотянулась. pole: в какую сторону торчит локоть.
func limb(c: int, a: Vector3, b: Vector3, pole: Vector3, side: Vector3, joint: float = 0.45) -> Vector3:
	var all: float = body.length(c)
	var l1: float = all * joint
	var l2: float = all - l1
	var to: Vector3 = b - a
	var d: float = clampf(to.length(), absf(l1 - l2) + 0.05, all - 0.03)
	var dir: Vector3 = to.normalized() if to.length() > 1e-4 else Vector3.DOWN
	var x: float = (d * d + l1 * l1 - l2 * l2) / (2.0 * d)
	var h: float = sqrt(maxf(l1 * l1 - x * x, 0.0))
	var elbow: Vector3 = a + dir * x + (pole - dir * pole.dot(dir)).normalized() * h
	var end: Vector3 = a + dir * d
	var n: int = body.count(c)
	var p: PackedVector3Array = PackedVector3Array()
	for i: int in n:
		var f: float = i / (n - 1.0)
		p.append(a.lerp(elbow, f / joint) if f < joint else elbow.lerp(end, (f - joint) / (1.0 - joint)))
	body.bend(c, p, side)
	return end


## Пальцы веером от запястья.
func fingers(first: int, n: int, wrist: Vector3, dir: Vector3, side: Vector3, spread: float, curl: float) -> void:
	for k: int in n:
		var u: float = (k - (n - 1) * 0.5) / maxf(1.0, (n - 1) * 0.5)
		strand(first + k, wrist + side * u * 0.045, (dir + side * u * spread).normalized(), side, 0.05, 1.3, k * 1.3 + first, curl)


## Ноги сами переставляются, когда тело ушло вперёд. rest: где каждая хотела бы стоять.
var _feet: PackedVector3Array = PackedVector3Array()
var _swing: PackedFloat32Array = PackedFloat32Array()
var _from: PackedVector3Array = PackedVector3Array()
func stride(delta: float, rest: PackedVector3Array, reach: float, lift: float, secs: float, at_once: int) -> PackedVector3Array:
	if _feet.is_empty():
		for r: Vector3 in rest:
			_feet.append(Vector3(r.x, ground(r), r.z))
			_from.append(r)
			_swing.append(0.0)
	var busy: int = 0
	for s: float in _swing:
		busy += 1 if s > 0.0 else 0
	for i: int in rest.size():
		var want: Vector3 = Vector3(rest[i].x, ground(rest[i]), rest[i].z)
		if _swing[i] > 0.0:
			_swing[i] = maxf(_swing[i] - delta / secs, 0.0)
			var t: float = 1.0 - _swing[i]
			_feet[i] = _from[i].lerp(want, smoothstep(0.0, 1.0, t)) + Vector3.UP * lift * sin(PI * t)
			if _swing[i] <= 0.0:
				_landed(i, want)
		elif busy < at_once and Vector2(_feet[i].x - want.x, _feet[i].z - want.z).length() > reach:
			_swing[i] = 1.0
			_from[i] = _feet[i]
			busy += 1
		else:
			_feet[i].y = ground(_feet[i])
	return _feet


func _landed(_i: int, _at: Vector3) -> void:
	pass


## На чём стоит нога в этой точке.
func ground(p: Vector3) -> float:
	return sea(p)


## Вода на этой точке.
func sea(p: Vector3) -> float:
	return ocean.height(p.x, p.z)


## Ещё до появления издалека доносится его зов. Уходит оно молча.
var _hail: int = 0
func _far_calls() -> void:
	if _hail == 0 and age > 1.2 + seed_k * 0.2:
		_hail = 1
		voiced.emit(str(data.get("voice", "")) + "_far", position - to_lamp() * 26.0 + Vector3.UP * 3.0, 1.0)


## Чудища немногословны: зов издалека и ещё раз или два за весь визит, с долгим молчанием между ними.
## Боль, гибель, шаги и плеск не считаются. Немые (silent) не звучат совсем.
var _said: int = 0
var _mute_till: float = 0.0
func may_say(id: String) -> bool:
	if data.get("silent", false):
		return false
	for tail: String in ["_hurt", "_death", "_turn", "_step", "_stroke", "_clap"]:
		if id.ends_with(tail):
			return true
	var cfg: Dictionary = Data.balance["guests"]
	if age < _mute_till or _said > int(cfg["calls"]):
		return false
	_said += 1
	_mute_till = age + randf_range(cfg["quiet"][0], cfg["quiet"][1])
	return true


## Голос раз в несколько секунд.
var _silence: float = -1.0
func call_out(delta: float, id: String, lo: float, hi: float, up: float = 1.5) -> bool:
	if _silence < 0.0:
		_silence = randf_range(1.5, lo)
	_silence -= delta
	if _silence > 0.0 or leaving or age < _mute_till or _said > int(Data.balance["guests"]["calls"]):
		return false
	_silence = randf_range(lo, hi)
	voiced.emit(id, position + Vector3.UP * up, 1.0)
	return true


## Задевает ли отрезок тело: {hit, t, point, head}.
func hit_test(a: Vector3, b: Vector3) -> Dictionary:
	if dying or body == null:
		return {"hit": false}
	var h: Dictionary = body.hit(a, b, 0.05)
	if h["hit"]:
		var zone: Array = data.get("head", [0, 0.88, 1.0])
		h["head"] = (float(h["chain"]) in zone[0] if zone[0] is Array else int(zone[0]) < 0 or int(h["chain"]) == int(zone[0])) and float(h["f"]) >= float(zone[1]) and float(h["f"]) <= float(zone[2])
	return h


## Куда смотреть при съёмке: середина тела у воды.
func focus() -> Vector3:
	var p: Vector3 = body.along(0, 0.6)
	return Vector3(p.x, clampf(p.y, 0.4, 5.0), p.z)


## Возвращает true, если удар последний.
func wound(damage: float, at: Vector3, dir: Vector3) -> bool:
	hp -= damage
	flinch = 1.0
	flinch_dir = Vector3(dir.x, 0, dir.z).normalized()
	fx.ink(at, 1.0)
	var last: bool = hp <= 0.0 and not dying
	if last:
		dying = true
		fx.ink(at, 1.8)
		fx.splash(Vector3(position.x, ocean.height(position.x, position.z), position.z), 2.2)
	var voice: String = str(data.get("voice", ""))
	if voice != "":
		voiced.emit(voice + ("_death" if last else "_hurt"), at, 1.0)
	return last


static func sphere_hit(a: Vector3, b: Vector3, c: Vector3, r: float) -> float:
	var d: Vector3 = b - a
	var m: Vector3 = a - c
	var aa: float = d.length_squared()
	var bb: float = m.dot(d)
	var disc: float = bb * bb - aa * (m.length_squared() - r * r)
	if disc < 0.0 or aa < 1e-6:
		return -1.0
	var t: float = (-bb - sqrt(disc)) / aa
	return t if t >= 0.0 and t <= 1.0 else -1.0
