extends Creature
## Ночное существо 10. Поднимается до глаз и смотрит. Луч заставляет его зажмуриться.

const UP: Vector3 = Vector3.UP
var _gaze: Vector3 = Vector3.ZERO
var _lid: float = 1.0
var _blink: float = 6.0
var _shut: float = 0.0
var _glare: float = 0.0


func _live(delta: float) -> void:
	surface(delta, 0.0, 0.45, 15.0)
	if not leaving:
		# Сначала только темя, потом остальное.
		var goal: float = -4.6 if age < 16.0 else 0.0
		rise = lerpf(rise, goal, 1.0 - exp(-delta * 0.16))
	if distance() > float(data["min_radius"]):
		position += to_lamp() * float(data["speed"]) * delta * maxf(0.0, sin(age * 0.2))
	call_out(delta, "n10_call", 16.0, 26.0, 4.0)
	var cam: Camera3D = get_viewport().get_camera_3d()
	var target: Vector3 = cam.global_position if cam else Vector3(0, 25, 0)
	var f: Vector3 = Vector3(target.x - position.x, 0, target.z - position.z).normalized().lerp(to_lamp(), 0.4).normalized()
	way = f if way == Vector3.ZERO else way.slerp(f, 1.0 - exp(-delta * 0.25)).normalized()
	f = way
	var side: Vector3 = f.cross(UP)
	var base: Vector3 = position + UP * (rise - 6.35 + 0.22 * sin(age * 0.35) - 3.0 * fold)
	var n: int = body.count(0)
	var p: PackedVector3Array = PackedVector3Array()
	for i: int in n:
		var u: float = i / (n - 1.0)
		p.append(base + UP * body.length(0) * u + f * (0.35 * sin(age * 0.27) + flinch_dir.dot(f) * flinch * 0.9 + 2.4 * fold) * u + side * (0.30 * sin(age * 0.19 + 1.0) + flinch_dir.dot(side) * flinch * 0.9) * u)
	body.bend(0, p, side)
	# Глаз на миг отвечает лампе, потом веки сходятся.
	var bright: float = lit()
	_glare = lerpf(_glare, bright, 1.0 - exp(-delta * 5.0))
	_blink -= delta
	if _blink < 0.0:
		_blink = randf_range(5.0, 11.0)
		_shut = 0.35
	_shut = maxf(_shut - delta, 0.8 if bright > 0.45 or flinch > 0.4 else 0.0)
	_lid = lerpf(_lid, 1.0 if _shut > 0.0 or fold > 0.1 else 0.12, 1.0 - exp(-delta * (3.2 if _shut > 0.0 else 1.6)))
	body.paint("glow_k", (0.10 + 1.6 * _glare) * (1.0 - fold))
	var mid: Vector3 = body.along(0, 0.47)
	var want: Vector3 = (target - (mid + f * 7.0)).normalized()
	_gaze = want if _gaze == Vector3.ZERO else _gaze.slerp(want, 1.0 - exp(-delta * 1.1)).normalized()
	for k: int in 2:
		var s: float = -1.0 if k == 0 else 1.0
		var eye: Vector3 = mid + f * 6.15 + side * s * 2.85 + UP * 0.10
		_ball(1 + k, eye, _gaze.lerp(f, 0.35).normalized(), 0.0)
		var out: Vector3 = (f + side * s * 0.30 + UP * 0.05).normalized()
		_ball(3 + k * 2, eye, out, lerpf(0.52, 0.0, _lid))
		_ball(4 + k * 2, eye, out, -lerpf(0.42, 0.0, _lid))
	for c: int in 14:
		var a: float = TAU * (c + 0.5) / 14.0
		var m: int = body.count(7 + c)
		var q: PackedVector3Array = PackedVector3Array()
		for i: int in m:
			var u: float = 0.93 - 0.09 * fposmod(c * 0.618, 1.0) - body.length(7 + c) * i / (m - 1.0) / body.length(0) * 0.85
			var r: float = _wide(u) + 0.10
			q.append(body.along(0, u) + (side * cos(a) * 0.95 + f * sin(a) * 1.05) * r + (side * -sin(a) + f * cos(a)) * (0.55 * sin(c * 2.3 + i * 1.3) + 0.10 * sin(age * 0.7 + c + i)))
		body.bend(7 + c, q, (side * -sin(a) + f * cos(a)))


## Глаз или веко: стоит на месте, лицом к look, open поворачивает вверх или вниз.
func _ball(c: int, at: Vector3, look: Vector3, open: float) -> void:
	var side: Vector3 = look.cross(UP).normalized()
	var g: Vector3 = look.rotated(side, open)
	var up: Vector3 = side.cross(g).normalized()
	body.bend(c, PackedVector3Array([at - up * 1.2 * 0.92, at, at + up * 1.2 * 0.92]), side, 0.92)


func _wide(u: float) -> float:
	return 8.5 if u < 0.42 else 8.5 * sqrt(maxf(0.0, 1.0 - pow((u - 0.42) / 0.582, 2.35)))


func _wet() -> void:
	var h: float = -body.point(0, 0).y / body.length(0)
	if h > 0.02 and h < 0.98:
		for i: int in 9:
			var a: float = PI * (i + 0.5) / 9.0
			shore(position + (way.cross(UP) * cos(a) * 0.93 + way * sin(a) * 1.03) * _wide(h), 0.9, 0.5)


func focus() -> Vector3:
	return position + UP * 2.5
