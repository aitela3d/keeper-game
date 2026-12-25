extends EventAct
## Под водой цепочкой идут огни. Под лучом гаснут, луч уходит, и загораются снова.

const N: int = 11
var _a: float = 0.0
var _round: float = 1.0
var _lit: PackedFloat32Array = PackedFloat32Array()


func begin() -> void:
	_round = 1.0 if randf() < 0.5 else -1.0
	_a = -0.75 * _round - (PI * 0.5 if main.on_dock() else 0.0)
	_lit.resize(N)
	_lit.fill(0.0)


func tick(delta: float, k: float) -> void:
	_a += _round * delta * 0.013
	var out: PackedVector4Array = PackedVector4Array()
	var beam: Vector3 = Vector3(-sin(main.lamp.heading), 0, -cos(main.lamp.heading))
	for i: int in N:
		var a: float = _a - _round * i * 0.095 + 0.012 * sin(age * 0.5 + i * 2.1)
		var r: float = 31.0 + 2.2 * sin(i * 1.7 + age * 0.05)
		var p: Vector3 = Vector3(sin(a), 0, -cos(a))
		var seen: float = smoothstep(0.982, 0.996, beam.dot(p)) * main.lamp.power
		_lit[i] = move_toward(_lit[i], 0.0 if seen > 0.25 else 1.0, delta * (2.2 if seen > 0.25 else 0.35))
		# Идущий качает фонарь: огонь то ближе к поверхности, то глубже.
		out.append(Vector4(p.x * r, p.z * r, 1.05 + 0.18 * sin(age * 1.9 + i * 1.3), _lit[i] * k * (0.75 + 0.25 * sin(age * 1.9 + i * 1.3))))
	main.ocean.lights(out, Vector3(0.55, 0.30, 0.10))


func end() -> void:
	main.ocean.lights(PackedVector4Array(), Vector3.ZERO)
