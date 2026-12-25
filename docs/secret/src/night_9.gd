extends Creature
## Ночное существо 9. Большое. Видна только часть, оно ворочается во сне.

const UP: Vector3 = Vector3.UP
var _roll: float = 0.0
var _turn: float = 0.0
var _next: float = 14.0
var _heave: float = 0.0


func _live(delta: float) -> void:
	surface(delta, 0.16, 0.55, 15.0)
	cruise(delta, float(data["speed"]), 0.04)
	call_out(delta, "n9_call", 13.0, 22.0, 3.0)
	_next -= delta
	if _next < 0.0 and not leaving:
		_next = randf_range(20.0, 30.0)
		_turn = 1.0
	var was: float = _turn
	_turn = maxf(_turn - delta / 11.0, 0.0)
	var k: float = smoothstep(0.0, 0.45, 1.0 - _turn) * smoothstep(1.0, 0.55, 1.0 - _turn) if _turn > 0.0 else 0.0
	_heave = lerpf(_heave, k + 0.5 * flinch, 1.0 - exp(-delta * 1.2))
	_roll = 0.10 * sin(age * 0.21) + 0.55 * _heave
	var side: Vector3 = way.cross(UP)
	var n: int = body.count(0)
	var p: PackedVector3Array = PackedVector3Array()
	var breath: float = sin(age * 0.42)
	for i: int in n:
		var f: float = i / (n - 1.0)
		var q: Vector3 = position + way * body.length(0) * (f - 0.5)
		# Концы всегда под водой: целиком его не увидеть.
		# Насколько верх выступает из воды. Рука согнута и лежит перед ним, кисть под водой.
		var out: float = table([[0.0, -3.0], [0.12, -0.6], [0.34, 1.6], [0.56, 3.0], [0.67, 1.5], [0.82, 1.3], [0.92, 0.5], [1.0, -1.4]], f)
		q.y = rise + out - body.radius(0, i) * 1.02 + 0.30 * breath * sin(f * PI) + _heave * table([[0.0, 0.0], [0.3, 1.6], [0.56, 3.2], [0.8, 2.4], [1.0, 0.0]], f) - fold * 2.0
		q += to_lamp() * (6.5 * pow(maxf(f - 0.60, 0.0) / 0.40, 1.5) - 1.5 * _heave * smoothstep(0.6, 1.0, f))
		p.append(q)
	body.bend(0, p, side.rotated(way, _roll))
	for i: int in n:
		body.swell(0, i, 1.0 + 0.025 * breath)
	for c: int in 14:
		var f: float = 0.16 + 0.60 * c / 13.0
		var s: float = 1.0 if c % 2 else -1.0
		var a: float = 0.15 + 0.35 * fposmod(c * 0.618, 1.0)
		var r: float = body.radius(0, roundi(f * (n - 1))) * 1.03
		var mid: Vector3 = body.along(0, f)
		var m: int = body.count(1 + c)
		var q: PackedVector3Array = PackedVector3Array()
		for i: int in m:
			var g: float = a + body.length(1 + c) * i / (m - 1.0) / r
			q.append(mid + (UP * cos(g) + side * s * sin(g)).rotated(way, _roll * 0.8) * r + way * 0.15 * sin(age * 0.8 + i + c) * i / m)
		body.bend(1 + c, q, way * s)
	if was > 0.62 and _turn <= 0.62 and _turn > 0.0:
		voiced.emit("n9_turn", position + UP * 2.0, 1.0)
		for i: int in 4:
			var at: Vector3 = body.along(0, 0.30 + 0.13 * i) - to_lamp() * -4.0
			fx.splash(Vector3(at.x, sea(at), at.z), 2.6, 1.2)


func _wet() -> void:
	for i: int in 9:
		var f: float = 0.18 + 0.72 * i / 8.0
		var c: Vector3 = body.along(0, f)
		var r: float = body.radius(0, roundi(f * (body.count(0) - 1)))
		var h: float = clampf(c.y / r, -1.0, 1.0)
		if absf(h) < 0.98:
			shore(c + to_lamp() * r * sqrt(1.0 - h * h), 0.7 + 0.5 * _heave, 0.45 + 0.4 * _heave)


func focus() -> Vector3:
	return position + UP * 2.0
