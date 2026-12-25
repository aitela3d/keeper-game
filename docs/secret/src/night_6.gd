extends Creature
## Ночное существо 6. Поёт хором. Под лучом замолкает и поворачивает головы. С каждым попаданием голосов меньше.

const UP: Vector3 = Vector3.UP
const HEADS: int = 9
var _low: PackedFloat32Array = PackedFloat32Array()
var _sing: float = 0.0
var _next: float = 4.0
var _hush: float = 0.0


func _live(delta: float) -> void:
	surface(delta, 0.25, 0.5, 9.0)
	cruise(delta, float(data["speed"]), 0.10)
	if _low.is_empty():
		_low.resize(HEADS)
	_hush = move_toward(_hush, 1.0 if lit() > 0.35 else 0.0, delta * 1.5)
	_next -= delta
	if _next < 0.0 and not leaving and _hush < 0.3 and rise > -1.5:
		_next = randf_range(9.0, 13.0)
		_sing = 1.0
		voiced.emit("n6_call", position + UP * 3.0, 1.0)
	_sing = maxf(_sing - delta / 6.5, 0.0)
	var open: float = smoothstep(0.0, 0.25, _sing) * smoothstep(1.0, 0.88, _sing) * (1.0 - _hush)
	var alive: int = ceili(HEADS * maxf(hp, 0.0) / float(data["hp"]))
	var f: Vector3 = to_lamp()
	var side: Vector3 = f.cross(UP)
	for k: int in HEADS:
		_low[k] = move_toward(_low[k], 0.0 if k < alive else 1.0, delta * 0.5)
		var a: float = TAU * k / HEADS + 0.4
		var ring: float = 0.0 if k == 0 else 1.05 + 0.25 * (k % 2)
		var r: Vector3 = side * cos(a) + f * sin(a)
		var len: float = body.length(k)
		var root: Vector3 = position + r * ring + UP * (rise + sea(position) * 0.7 - 1.0 - _low[k] * (len + 1.0) - fold * 2.0)
		var n: int = body.count(k)
		var p: PackedVector3Array = PackedVector3Array([root])
		for i: int in n - 1:
			var u: float = (i + 0.5) / (n - 1)
			# Канон: качание бежит по кругу. Головы чуть запрокинуты, когда поют.
			var x: float = 0.22 * sin(age * 0.7 - u * 1.8 - k * 0.7) * u + cos(a) * 0.16 * u + flinch_dir.dot(side) * flinch * 0.4 * u
			var z: float = 0.16 * sin(age * 0.5 - u * 1.4 - k * 0.7 + 1.0) * u + sin(a) * 0.14 * u + smoothstep(0.72, 0.95, u) * (0.55 - 0.75 * open + 0.35 * _hush) + flinch_dir.dot(f) * flinch * 0.4 * u + fold * 1.5 * u
			p.append(p[i] + (UP + side * x + f * z).normalized() * len / (n - 1))
		var look: float = 0.45 * sin(age * 0.31 + k * 2.0) * (1.0 - _hush)
		body.bend(k, p, side.rotated(UP, look))
		body.swell(k, n - 1, 1.0 + 0.10 * open)
		body.swell(k, n - 2, 1.0 + 0.16 * open * (0.7 + 0.3 * sin(age * 11.0 + k)))


func focus() -> Vector3:
	return position + UP * 1.9
