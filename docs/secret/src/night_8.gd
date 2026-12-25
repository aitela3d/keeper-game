extends Creature
## Ночное существо 8. Летит на лампу. Чем ярче, тем ближе.

const UP: Vector3 = Vector3.UP
var _flap: float = 0.0
var _vel: Vector3 = Vector3.ZERO
var _spot: Vector3
var _dive: float = 0.0
var _next: float = 7.0
var _fall: float = 0.0
var _start: float = 0.0


func _ready() -> void:
	super._ready()
	_start = atan2(position.x, -position.z)
	position.y = -3.0
	fx.splash(Vector3(position.x, 0.0, position.z), 1.6)


func _live(delta: float) -> void:
	fade = move_toward(fade, 1.0 if leaving and not dying and distance() > 72.0 else 0.0, delta / 1.6)
	rise = 0.0
	if dying:
		_die(delta)
	else:
		_next -= delta
		if _next < 0.0 and not leaving:
			_next = randf_range(8.0, 13.0)
			_dive = 1.0
			voiced.emit("n8_call", position, 1.0)
		_dive = maxf(_dive - delta * 0.22, 0.0)
		var a: float = _start + 0.75 * sin(age * 0.21 + seed_k) + 0.20 * sin(age * 0.9)
		var r: float = lerpf(42.0, 30.0, lamp_on) + 9.0 * sin(age * 0.33) - 15.0 * sin(PI * _dive)
		var h: float = 13.0 + 6.0 * sin(age * 0.41 + seed_k) + 1.4 * sin(age * 1.9) + 6.0 * sin(PI * _dive)
		_spot = Vector3(sin(a) * r, h, -cos(a) * r)
		if leaving:
			_spot = position + Vector3(position.x, 0, position.z).normalized() * 30.0 + UP * 7.0
			gone = gone or fade >= 1.0
		var want: Vector3 = (_spot - position).limit_length(10.0) * 0.1 * float(data["speed"]) * (1.0 + 0.7 * flinch + 0.6 * _dive)
		_vel = _vel.lerp(want + flinch_dir * flinch * 5.0, 1.0 - exp(-delta * 1.6))
	position += _vel * delta
	var go: Vector3 = Vector3(_vel.x, 0, _vel.z)
	if go.length() > 0.3:
		way = (go.normalized() if way == Vector3.ZERO else way.slerp(go.normalized(), 1.0 - exp(-delta * 2.0))).normalized()
	elif way == Vector3.ZERO:
		way = to_lamp()
	var lift: float = clampf(_vel.y * 0.12, -0.4, 0.6)
	_flap += delta * (8.5 + 5.0 * lift + 6.0 * flinch) * (1.0 - fold)
	var side: Vector3 = way.cross(UP)
	var dir: Vector3 = (way * 0.75 + UP * (0.62 + lift * 0.5) + side * 0.1 * sin(age * 1.3)).normalized()
	var bob: Vector3 = UP * 0.22 * cos(_flap)
	var n: int = body.count(0)
	var p: PackedVector3Array = PackedVector3Array()
	for i: int in n:
		var f: float = i / (n - 1.0)
		var sag: float = pow(1.0 - f, 1.6)
		p.append(position + bob + dir * body.length(0) * (f - 0.65) - UP * 0.45 * sag - way * (0.3 * sag + 0.15 * sin(_flap - 1.2) * sag))
	body.bend(0, p, side)
	var top: Vector3 = side.cross(dir).normalized()
	for k: int in 4:
		var s: float = 1.0 if k % 2 else -1.0
		var fore: bool = k < 2
		var root: Vector3 = body.along(0, 0.79 if fore else 0.66) + top * 0.10 + side * s * 0.12
		var m: int = body.count(1 + k)
		var step: float = body.length(1 + k) / (m - 1)
		var q: PackedVector3Array = PackedVector3Array([root])
		for i: int in m - 1:
			var f: float = (i + 0.5) / (m - 1)
			var b: float = 0.22 + 0.95 * sin(_flap - f * 1.1 - (0.0 if fore else 0.5)) * (0.55 + 0.45 * f)
			b = lerpf(b, 1.25 + 0.3 * sin(age * 9.0 + k), fold)
			q.append(q[i] + (side * s * cos(b) + top * sin(b) + dir * (0.18 if fore else -0.42)).normalized() * step)
		body.bend(1 + k, q, (dir + top * 0.35 * cos(_flap)).normalized() * s)
	for k: int in 2:
		var s: float = 1.0 if k else -1.0
		strand(5 + k, body.along(0, 0.985) + side * s * 0.07, (dir + side * s * 0.55 + UP * 0.2).normalized(), side, 0.08, 2.6, k * 1.3, 0.35)
	for k: int in 4:
		var s: float = 1.0 if k % 2 else -1.0
		strand(7 + k, body.along(0, 0.74 - 0.05 * (k / 2)) + side * s * 0.14 - top * 0.12, (-UP + side * s * 0.25 - way * (0.2 + 0.05 * _vel.length())).normalized(), side, 0.18, 2.1, k * 1.7)


## Падает, кружась, и гаснет в воде.
func _die(delta: float) -> void:
	_vel = _vel.lerp(Vector3(_vel.x * 0.6, -8.5, _vel.z * 0.6), 1.0 - exp(-delta * 1.4))
	_fall += delta
	way = way.rotated(UP, delta * 2.6)
	if position.y < 0.0:
		if _vel.y < -3.0:
			fx.splash(Vector3(position.x, sea(position), position.z), 1.8)
			_vel = Vector3(0, -1.1, 0)
		fold = 1.0
		_vel = Vector3(0, -1.1, 0)
	gone = gone or position.y < -5.0 or _fall > 14.0


func focus() -> Vector3:
	return position


func to_lamp() -> Vector3:
	return -Vector3(position.x, 0, position.z).normalized()
