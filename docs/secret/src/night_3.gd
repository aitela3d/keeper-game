extends Creature
## Ночное существо 3. Плывёт на спине, лицом в туман. В луче перестаёт грести и просто лежит.

const UP: Vector3 = Vector3.UP
var _stroke: float = 0.0
var _limp: float = 0.0


func _live(delta: float) -> void:
	surface(delta, 0.4, 0.5, 8.0)
	_limp = move_toward(_limp, 1.0 if lit() > 0.35 else 0.0, delta * 0.8)
	var before: float = _stroke
	_stroke += delta * 1.15 * (1.0 - _limp) * (1.0 + flinch * 1.5)
	var pull: float = 0.5 + 0.5 * cos(_stroke * 2.0)
	cruise(delta, float(data["speed"]) * (0.35 + 0.75 * pull) * (1.0 - 0.9 * _limp), 0.30)
	call_out(delta, "n3_call", 10.0, 18.0, 0.5)
	var side: Vector3 = UP.cross(way)
	var n: int = body.count(0)
	var p: PackedVector3Array = PackedVector3Array()
	var roll: float = 0.24 * sin(_stroke) * (1.0 - _limp)
	for i: int in n:
		var f: float = i / (n - 1.0)
		var q: Vector3 = position + way * body.length(0) * (f - 0.5) + side * 0.07 * sin(_stroke - f * 2.5)
		q.y = sea(q) * 0.8 + rise + 0.02 + 0.10 * smoothstep(0.75, 1.0, f) - 0.16 * smoothstep(0.35, 0.0, f) - fold * 1.2 * sin(f * PI)
		p.append(q)
	body.bend(0, p, side.rotated(way, roll))
	var feet: Vector3 = body.point(0, 0)
	for k: int in 2:
		var s: float = 1.0 if k == 0 else -1.0
		strand(1 + k, feet + side * s * 0.17 + way * 0.1, (-way - UP * (0.12 - 0.10 * sin(age * 3.0 + k * PI) * (1.0 - _limp)) + side * s * (0.05 + 0.25 * _limp)).normalized(), side, 0.10 * (1.0 - _limp) + 0.03, 3.0, k * PI, 0.0)
	for k: int in 2:
		var s: float = 1.0 if k == 0 else -1.0
		var a: float = _stroke + k * PI
		var sh: Vector3 = body.along(0, 0.665) + side * s * 0.36 + UP * 0.02
		# Рука прямая над водой, в воде согнута. Взмах идёт от бедра через верх за голову.
		var air: float = maxf(0.0, sin(a))
		var dir: Vector3 = (-way * cos(a) + UP * sin(a) * 0.95 + side * s * (0.30 + 0.25 * (1.0 - air))).normalized()
		dir = dir.slerp((side * s + way * 0.15).normalized(), _limp).normalized()
		limb(3 + k, sh, sh + dir * body.length(3) * (0.985 - 0.22 * maxf(0.0, -sin(a)) * (1.0 - _limp)), side * s + UP * 0.3, side.rotated(way, 0.5 * s), 0.46)
		var was: float = fposmod(before + k * PI, TAU)
		if was < PI and fposmod(a, TAU) >= PI and rise > -0.8:
			var hand: Vector3 = body.point(3 + k, body.count(3 + k) - 1)
			fx.splash(Vector3(hand.x, sea(hand), hand.z), 0.5, 0.3)
			voiced.emit("n3_stroke", hand, 0.6)
	for k: int in 9:
		var a: float = TAU * k / 9.0
		strand(5 + k, body.along(0, 0.985) + side * cos(a) * 0.10 - UP * (0.02 + 0.08 * absf(sin(a))), (way * 0.35 * _limp - way * (0.7 - 0.7 * _limp) + side * cos(a) * (0.55 + 0.6 * _limp) - UP * 0.10).normalized(), side, 0.32, 0.8, k * 1.9)


func focus() -> Vector3:
	return body.along(0, 0.7) + UP * 0.4
