extends Creature
## Ночное существо 1.

const TALL: float = 12.4
## Где на теле держатся отростки: место, бок, как далеко в сторону.
const STRANDS: Array = [[0.60, 0.55], [0.63, -0.55], [0.69, 0.5], [0.72, -0.5], [0.77, 0.45], [0.80, -0.45], [0.84, 0.4], [0.86, -0.4]]

var _walk: float = 0.0
var _voice: float = 3.0


func _live(delta: float) -> void:
	surface(delta)
	var f: Vector3 = to_lamp()
	if not leaving and distance() > float(data["min_radius"]):
		var pace: float = maxf(0.0, sin(age * 0.55)) * float(data["speed"]) * (0.25 if flinch > 0.3 else 1.0)
		_walk += pace * delta
		if _walk > 1.9:
			_walk = 0.0
			fx.splash(Vector3(position.x, ocean.height(position.x, position.z), position.z), 0.55, 0.5)
		position += (f - f.cross(Vector3.UP) * 0.5 * sin(age * 0.09 + 2.0)) * pace * delta
	_voice -= delta
	if _voice < 0.0 and not leaving:
		_voice = randf_range(9.0, 16.0)
		voiced.emit("night_breath", position + Vector3.UP * 5.0, 1.0)
	_shape(f)


func _shape(front: Vector3) -> void:
	var side: Vector3 = front.cross(Vector3.UP)
	var root: Vector3 = position + Vector3.UP * (rise - 1.75 + ocean.height(position.x, position.z) * 0.35)
	var n: int = body.count(0)
	var p: PackedVector3Array = PackedVector3Array([root])
	var step: float = TALL / (n - 1)
	for i: int in n - 1:
		var f: float = (i + 0.5) / (n - 1)
		# Углы вместо смещений: тело изгибается, но не растягивается. Голова в конце остаётся прямой.
		var tilt: float = 0.10 + 0.16 * sin(age * 0.41 - f * 1.9) * f + 1.75 * smoothstep(0.72, 0.85, f)
		var roll: float = 0.20 * sin(age * 0.62 - f * 2.6) * f + flinch * 0.30 * sin(age * 23.0 + f * 7.0) * f
		tilt += flinch_dir.dot(front) * flinch * 0.55 * f
		roll += flinch_dir.dot(side) * flinch * 0.55 * f
		if fold > 0.0:
			tilt = lerpf(tilt, 1.2 + sin(f * 9.0) * 1.7, fold)
			roll = lerpf(roll, cos(f * 8.0) * 1.4, fold)
		p.append(p[i] + (Vector3.UP * cos(tilt) + front * sin(tilt) + side * sin(roll)).normalized() * step)
	body.bend(0, p, side)
	for k: int in 2:
		_arm(1 + k, -1.0 if k == 0 else 1.0, side, front)
	for k: int in STRANDS.size():
		var c: int = 9 + k
		var s: float = signf(STRANDS[k][1])
		var o: Vector3 = body.along(0, STRANDS[k][0]) + side * s * 0.14
		var q: PackedVector3Array = PackedVector3Array()
		for i: int in body.count(c):
			var f: float = i / (body.count(c) - 1.0)
			q.append(o + side * float(STRANDS[k][1]) * 0.62 * sin(f * 1.9) - Vector3.UP * body.length(c) * pow(f, 1.25) + front * 0.35 * sin(age * 0.7 + f * 3.0 + k * 1.7) * f + flinch_dir * flinch * f * 0.8)
		body.bend(c, q, side)


## Длинная рука: плечо, локоть в сторону, кисть опущена в воду.
func _arm(c: int, s: float, side: Vector3, front: Vector3) -> void:
	var slow: float = sin(age * 0.55 + s) * 0.35
	var shoulder: Vector3 = body.along(0, 0.357) + side * s * 0.36
	var elbow: Vector3 = shoulder + side * s * (1.25 + 0.25 * flinch) - Vector3.UP * 1.45 - front * (0.35 - slow * 0.5)
	var wrist: Vector3 = elbow - side * s * 0.55 - Vector3.UP * 2.85 + front * (1.25 + slow)
	wrist = wrist.lerp(shoulder - Vector3.UP * 4.9, fold)
	var n: int = body.count(c)
	var q: PackedVector3Array = PackedVector3Array()
	for i: int in n:
		var f: float = i / (n - 1.0) * 2.0
		# Локоть острый, но кожа на нём скруглена.
		var a: Vector3 = shoulder.lerp(elbow, minf(f, 1.0)) if f < 1.0 else elbow.lerp(wrist, f - 1.0)
		q.append(a)
	body.bend(c, q, side)
	var down: Vector3 = (wrist - elbow).normalized()
	for k: int in 3:
		var fc: int = 3 + (0 if s < 0.0 else 3) + k
		var spread: Vector3 = side * (k - 1.0) * 0.34 + front * (0.25 + 0.12 * sin(age * 0.9 + k + s))
		var t: PackedVector3Array = PackedVector3Array()
		for i: int in body.count(fc):
			var f: float = i / (body.count(fc) - 1.0)
			t.append(wrist + side * (k - 1.0) * 0.05 + (down + spread * f).normalized() * body.length(fc) * f - front * 0.30 * f * f)
		body.bend(fc, t, side)
